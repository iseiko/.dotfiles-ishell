import qs
import qs.components
pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Power profiles through TLP: `tlpctl get` and `tlpctl set <profile>`.
// tlpctl talks to the tlp-pd service (TLP 1.9 or newer), which has to be running:
//   sudo systemctl enable --now tlp-pd
Singleton {
  id: root

  readonly property var profiles: [
    { id: "power-saver", name: "Power saver", detail: "Longest battery life" },
    { id: "balanced",    name: "Balanced",    detail: "For everyday use" },
    { id: "performance", name: "Performance", detail: "Fastest, uses more power" }
  ]

  property string current: ""                        // "" = tlpctl didn't answer
  readonly property bool available: current !== ""

  Process {
    id: getProc
    command: ["tlpctl", "get"]
    stdout: StdioCollector {
      onStreamFinished: root.current = text.trim()
    }
  }

  function refresh() {
    if (!getProc.running) getProc.running = true
  }

  // TLP changes the profile by itself when you plug or unplug the charger
  Timer {
    interval: 3000
    repeat: true
    running: Visibilities.battery
    onTriggered: root.refresh()
  }

  Process {
    id: setProc
    onExited: root.refresh()
  }

  function set(profile) {
    if (setProc.running) return
    current = profile                 // show the choice right away
    setProc.command = ["tlpctl", "set", profile]
    setProc.running = true
  }

  Component.onCompleted: refresh()
}
