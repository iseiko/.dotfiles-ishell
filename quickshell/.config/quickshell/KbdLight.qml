pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The backlight of the KEYBOARD, if it has one: /sys/class/leds/<something>kbd_backlight.
// It is read from /sys and changed with `brightnessctl`, like the screen's brightness.
Singleton {
  id: root

  property string device: ""     // e.g. "tpacpi::kbd_backlight"
  property real current: 0
  property real maximum: 0

  readonly property bool available: device !== "" && maximum > 0
  readonly property real level: maximum > 0 ? current / maximum : 0   // 0 to 1

  // The stages to choose from. Keyboards often have only 2 or 3 levels, so there are three
  // stages (off, 50% and 100%), or two (off, on) when the keyboard only has one level.
  readonly property var stages: maximum === 1
    ? [ { name: "Off", level: 0 }, { name: "On", level: 1 } ]
    : [ { name: "Off", level: 0 }, { name: "50%", level: 0.5 }, { name: "100%", level: 1 } ]

  // The stage that is closest to the current level
  readonly property int stage: {
    let best = 0
    for (let i = 1; i < stages.length; i++) {
      if (Math.abs(stages[i].level - level) < Math.abs(stages[best].level - level)) best = i
    }
    return best
  }

  // It changed, from your keyboard's keys, or from the panel: show the panel
  onLevelChanged: Osd.notify("kbdlight")

  // Find the keyboard backlight, once, at startup (prints nothing if there is none)
  Process {
    running: true
    command: [
      "sh", "-c",
      'for d in /sys/class/leds/*kbd_backlight*; do [ -e "$d" ] && basename "$d" && break; done'
    ]
    stdout: StdioCollector {
      onStreamFinished: root.device = text.trim()
    }
  }

  FileView {
    path: root.device !== "" ? "/sys/class/leds/" + root.device + "/max_brightness" : ""
    onLoaded: root.maximum = parseInt(text()) || 0
  }

  FileView {
    id: currentFile
    path: root.device !== "" ? "/sys/class/leds/" + root.device + "/brightness" : ""
    onLoaded: root.current = parseInt(text()) || 0
  }

  // The keys of the keyboard change it without telling us, so read it again now and then
  Timer {
    interval: 400
    repeat: true
    running: root.device !== ""
    onTriggered: currentFile.reload()
  }

  // level: 0 to 1
  function set(level) {
    if (!available) return
    const value = Math.round(Math.max(0, Math.min(1, level)) * maximum)
    current = value   // show it right away
    Quickshell.execDetached(["brightnessctl", "-d", device, "set", String(value)])
  }

  // Off -> 50% -> 100% -> off...
  function cycle() {
    if (!available) return
    set(stages[(stage + 1) % stages.length].level)
  }
}
