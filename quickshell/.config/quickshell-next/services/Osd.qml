pragma Singleton

import qs
import Quickshell
import QtQuick

// Decides what appears when volume, brightness or the keyboard backlight changes.
// `kind` is "volume", "brightness" or "kbdlight".
//   - A change from the keyboard shows the compact indicator (OsdIndicator.qml).
//   - Clicking the bar opens the full page.
Singleton {
  id: root

  property string hud: ""          // kind shown by the compact indicator, "" = hidden
  signal bumped()                  // a change was asked for past either end of the range

  Timer {
    id: hudTimer
    interval: 1600
    onTriggered: root.hud = ""
  }

  property bool hoveredVolume: false
  property bool hoveredBrightness: false
  readonly property bool hovered: hoveredVolume || hoveredBrightness

  // Values settle while the shell starts; stay quiet until then
  property bool ready: false
  Timer {
    interval: 3000
    running: true
    onTriggered: root.ready = true
  }

  Timer {
    id: hideTimer
    interval: 2200
    onTriggered: {
      if (root.hovered || Visibilities.fromMenu) return
      if (Visibilities.osd) Visibilities.closeAll()
    }
  }

  Connections {
    target: Visibilities
    function onPageChanged() {
      if (Visibilities.osd) hideTimer.restart()
      else hideTimer.stop()
      if (Visibilities.page !== "" && !Visibilities.notifications) root.hide()
    }
  }

  onHoveredChanged: if (!hovered && Visibilities.osd) hideTimer.restart()

  // Something changed by itself (a keybind).
  function notify(kind) { if (ready) show(kind) }

  // Stays out of the way of an open page, which may be the very control being used
  function show(kind) {
    if (Visibilities.page !== "" && !Visibilities.notifications) return
    hud = kind
    hudTimer.restart()
  }

  function hide() {
    hudTimer.stop()
    hud = ""
  }

  function open(kind) {
    Visibilities.open(kind)
    hideTimer.restart()
  }

  function toggle(kind) {
    if (Visibilities.page === kind) Visibilities.closeAll()
    else open(kind)
  }
}
