import qs
import qs.components
pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

// The shell is the notification daemon (so only one of mako, dunst or swaync can run at the same
// time), and this keeps what arrives:
//   - `items`: the history, newest first. This is what the notification center shows.
//   - `toasting`: the ones that are on screen as popups right now. A popup goes away by itself, but
//     the notification stays in the history until you clear it.
// The history is saved in ~/.local/state/quickshell/notifications.json, so it survives restarts.
Singleton {
  id: root

  // { id, liveId, appName, appIcon, image, summary, body, urgency, timeout, time }
  property var items: []
  property var toasting: []
  property bool dnd: false            // do not disturb: no popups (urgent ones still show)
  property real now: Date.now()       // for "5 min ago", updated every little while

  readonly property var toastEntries: items.filter(e => toasting.indexOf(e.id) >= 0)

  property int counter: 0

  readonly property string stateFile:
    (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell/notifications.json"

  // ---- Receiving ------------------------------------------------------------------
  NotificationServer {
    id: server
    actionsSupported: true
    bodySupported: true
    bodyMarkupSupported: true
    imageSupported: true

    // Each notification is kept alive (tracked), so its action buttons keep working in the center
    onNotification: notification => {
      notification.tracked = true
      root.add(notification)
    }
  }

  function add(n) {
    const entry = {
      id: Date.now() + "-" + (counter++),
      liveId: n.id,                    // to find the live notification again, for its actions
      appName: n.appName || "",
      appIcon: n.appIcon || "",
      image: n.image || "",
      summary: n.summary || "",
      body: n.body || "",
      urgency: n.urgency,
      timeout: n.expireTimeout,
      time: Date.now()
    }

    items = [entry].concat(items).slice(0, 200)

    const critical = n.urgency === NotificationUrgency.Critical
    if (!dnd || critical) toasting = toasting.concat([entry.id])

    saveTimer.restart()
  }

  // The live notification of an entry (it has the action buttons), or null if it is gone:
  // the app closed it, or the shell was restarted since
  function liveFor(entry) {
    for (const n of server.trackedNotifications.values) {
      if (n.id === entry.liveId) return n
    }
    return null
  }

  // ---- Popups ---------------------------------------------------------------------
  function hideToast(id) {
    toasting = toasting.filter(i => i !== id)
  }

  // ---- Clearing -------------------------------------------------------------------
  function remove(entry) {
    const live = liveFor(entry)
    if (live) live.dismiss()
    items = items.filter(e => e.id !== entry.id)
    hideToast(entry.id)
    saveTimer.restart()
  }

  function removeApp(appName) {
    for (const e of items.filter(e => (e.appName || "Other") === (appName || "Other"))) remove(e)
  }

  function clearAll() {
    for (const n of Array.from(server.trackedNotifications.values)) n.dismiss()
    items = []
    toasting = []
    saveTimer.restart()
  }

  // ---- "5 min" ----------------------------------------------------------------------
  Timer {
    interval: 30000
    repeat: true
    running: Visibilities.notifications
    onTriggered: root.now = Date.now()
  }

  function ago(time) {
    const seconds = Math.max(0, (now - time) / 1000)
    if (seconds < 60) return "now"
    if (seconds < 3600) return Math.floor(seconds / 60) + " min"
    if (seconds < 86400) return Math.floor(seconds / 3600) + " h"
    return Math.floor(seconds / 86400) + " d"
  }

  // ---- Saving and loading -----------------------------------------------------------
  property bool loaded: false   // nothing is saved before the file was read (it would be overwritten)

  FileView {
    path: root.stateFile
    printErrors: false
    onLoaded: {
      try {
        const data = JSON.parse(text())
        root.dnd = data.dnd === true
        // The old ones have no live notification anymore: their ids would be mixed up with new ones
        const old = (data.items || []).map(e => Object.assign({}, e, { liveId: -1 }))
        root.items = root.items.concat(old).slice(0, 200)
      } catch (e) {
        console.warn("notifications.json could not be read:", e.message)
      }
      root.loaded = true
    }
    onLoadFailed: root.loaded = true   // there is no file yet
  }

  Timer {
    id: saveTimer
    interval: 800
    onTriggered: root.save()
  }

  onDndChanged: saveTimer.restart()

  function save() {
    if (!loaded) return

    // The last 100, with short texts: the file goes to the command as an argument, which is limited
    const data = {
      dnd: dnd,
      items: items.slice(0, 100).map(e => Object.assign({}, e, {
        summary: e.summary.slice(0, 120),
        body: e.body.slice(0, 300),
        image: e.image.startsWith("image://") ? "" : e.image   // those only exist while the shell runs
      }))
    }

    Quickshell.execDetached([
      "sh", "-c", 'mkdir -p "$(dirname "$0")" && printf "%s\\n" "$1" > "$0"',
      stateFile, JSON.stringify(data)
    ])
  }
}
