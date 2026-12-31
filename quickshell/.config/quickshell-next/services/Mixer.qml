import qs
import qs.components
pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The volume of each PROGRAM that is playing sound (Spotify, the browser...).
//
// It uses `pactl`, which PipeWire answers to (through pipewire-pulse), because it tells exactly
// which streams are playing right now ("corked" = paused) and lets you change each one.
// `pactl -f json list sink-inputs` gives one entry for each stream of each program.
Singleton {
  id: root

  // Programs that are playing: { key, name, icon, ids, volume (0 to 1), muted, playing }
  property var apps: []

  // What the panel lists. It holds on for a few seconds after a program stops, so the list doesn't
  // vanish under your mouse while you are changing a volume.
  property var shown: []

  // The dropdown only exists while sound comes from more than one program
  readonly property bool available: shown.length > 1

  onAppsChanged: {
    if (apps.length > 1) {
      shown = apps
      holdTimer.stop()
    } else if (shown.length > 1 && !holdTimer.running) {
      holdTimer.start()
    }
  }

  Timer {
    id: holdTimer
    interval: 4000
    onTriggered: root.shown = root.apps.length > 1 ? root.apps : []
  }

  function label(app) {
    return app.name.charAt(0).toUpperCase() + app.name.slice(1)
  }

  // ---- Reading ----------------------------------------------------------------

  function parse(text) {
    let inputs = []
    try { inputs = JSON.parse(text) } catch (e) { inputs = [] }

    // A browser with three tabs making sound is ONE program with three streams
    const groups = {}
    const order = []

    for (const input of inputs) {
      const p = input.properties || {}
      const name = p["application.name"] || p["media.name"] || "Unknown"
      const key = (p["application.process.binary"] || name).toLowerCase()

      const percents = Object.values(input.volume || {}).map(c => parseInt(c.value_percent) || 0)
      const volume = percents.length > 0 ? Math.max.apply(null, percents) / 100 : 0

      if (!groups[key]) {
        groups[key] = {
          key: key,
          name: name,
          icon: p["application.icon_name"] || p["application.icon-name"] || "",
          ids: [],
          volume: 0,
          muted: true,
          playing: false,
          loudestPlaying: 0,
          loudestAny: 0
        }
        order.push(key)
      }

      const g = groups[key]
      g.ids.push(String(input.index))
      g.loudestAny = Math.max(g.loudestAny, volume)
      if (input.corked === false) {
        g.playing = true
        g.loudestPlaying = Math.max(g.loudestPlaying, volume)
        g.muted = g.muted && input.mute === true
      }
    }

    // The volume shown is the one of the streams that are playing: a paused tab of the browser
    // may still be at 100% and that is not what you hear
    for (const k of order) {
      const g = groups[k]
      g.volume = g.playing ? g.loudestPlaying : g.loudestAny
      if (!g.playing) g.muted = false
    }

    apps = order.map(k => groups[k]).filter(g => g.playing)
  }

  Process {
    id: listProc
    command: ["pactl", "-f", "json", "list", "sink-inputs"]
    stdout: StdioCollector {
      onStreamFinished: root.parse(text)
    }
  }

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  // pactl prints a line whenever a stream appears, changes or goes away
  Process {
    running: Visibilities.volume
    command: ["pactl", "subscribe"]
    stdout: SplitParser {
      onRead: data => { if (data.indexOf("sink-input") >= 0) debounce.restart() }
    }
  }
  Timer {
    id: debounce
    interval: 200
    onTriggered: root.refresh()
  }

  Component.onCompleted: refresh()

  // ---- Changing ---------------------------------------------------------------

  // A slider sends many values while dragging, so the latest one is applied every little while
  property var pending: ({})

  Timer {
    id: applyTimer
    interval: 70
    onTriggered: root.flush()
  }

  function flush() {
    const todo = pending
    pending = ({})

    for (const key of Object.keys(todo)) {
      const percent = Math.round(Math.max(0, Math.min(1, todo[key].volume)) * 100) + "%"
      // $0 is the volume, the rest are the streams of that program: all of them get the same
      Quickshell.execDetached([
        "sh", "-c",
        'v="$0"; for i in "$@"; do pactl set-sink-input-volume "$i" "$v"; done',
        percent
      ].concat(todo[key].ids))
    }
  }

  function setVolume(app, v) {
    pending[app.key] = { volume: v, ids: app.ids }
    applyTimer.start()

    // Show the new value at once, without waiting for pactl to answer
    apps = apps.map(a => a.key === app.key ? Object.assign({}, a, { volume: v }) : a)
  }

  function toggleMute(app) {
    const mute = app.muted ? "0" : "1"
    Quickshell.execDetached([
      "sh", "-c",
      'm="$0"; for i in "$@"; do pactl set-sink-input-mute "$i" "$m"; done',
      mute
    ].concat(app.ids))
  }
}
