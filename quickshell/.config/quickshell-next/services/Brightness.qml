import qs
import qs.components
pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Screen brightness.
//
//  - A laptop screen: read from /sys and changed with `brightnessctl`.
//  - Monitors of a desktop PC: read and changed with `ddcutil` (DDC/CI, over the monitor cable).
//
// If there is neither, `available` is false and the brightness UI hides itself.
Singleton {
  id: root

  property string backend: ""      // "backlight", "ddc" or "" (nothing found)
  property string device: ""       // backlight: the name of the device
  property var buses: []           // ddc: the I2C bus numbers of the monitors
  property real current: 0
  property real maximum: 1

  readonly property bool available: backend === "backlight" ? (device !== "" && maximum > 1)
                                  : backend === "ddc" ? (buses.length > 0 && maximum > 0)
                                  : false
  readonly property real value: maximum > 0 ? current / maximum : 0   // 0 to 1

  property bool known: false
  property real pendingDelta: 0
  onValueChanged: if (known) Osd.notify("brightness")

  function learn(v) {
    if (known && (pending >= 0 || apply.running || settle.running)) return
    current = v
    if (!known && maximum > 1) {
      known = true
      if (pendingDelta !== 0) { const d = pendingDelta; pendingDelta = 0; change(d) }
    }
  }
  Timer { id: settle; interval: 300 }

  // ---- Finding what to control, once, at startup ----------------------------

  // A laptop screen first
  Process {
    running: true
    command: ["sh", "-c", "ls /sys/class/backlight 2>/dev/null | head -n 1"]
    stdout: StdioCollector {
      onStreamFinished: {
        const name = text.trim()
        if (name !== "") {
          root.device = name
          root.backend = "backlight"
        } else {
          detectProc.running = true   // no laptop screen: try the monitors
        }
      }
    }
  }

  // Monitors that answer to ddcutil. "ddcutil detect --brief" lists them like:
  //   Display 1
  //      I2C bus:  /dev/i2c-5
  Process {
    id: detectProc
    command: ["ddcutil", "detect", "--brief"]
    stdout: StdioCollector {
      onStreamFinished: {
        const found = []
        let valid = false
        for (const line of text.split("\n")) {
          if (/^Display\s+\d+/.test(line)) valid = true
          else if (/^(Invalid display|Phantom display)/i.test(line)) valid = false

          const m = line.match(/I2C bus:\s*\/dev\/i2c-(\d+)/)
          if (m && valid) found.push(m[1])
        }

        root.buses = found
        if (found.length > 0) {
          root.backend = "ddc"
          readProc.command = ["ddcutil", "--bus", found[0], "getvcp", "10", "--brief"]
          readProc.running = true
        } else {
          console.warn("Brightness: ddcutil found no monitor. Is i2c-dev loaded, and are you in the i2c group?")
        }
      }
    }
  }

  // The current brightness of the first monitor. In brief mode it looks like: "VCP 10 C 50 100"
  Process {
    id: readProc
    stdout: StdioCollector {
      onStreamFinished: {
        const m = text.match(/VCP\s+10\s+\w+\s+(\d+)\s+(\d+)/)
        if (m) {
          root.maximum = parseInt(m[2]) || 100
          root.learn(parseInt(m[1]) || 0)
        }
      }
    }
  }

  // ---- A laptop screen ------------------------------------------------------

  FileView {
    path: root.backend === "backlight" ? "/sys/class/backlight/" + root.device + "/max_brightness" : ""
    blockLoading: true
    onLoaded: {
      root.maximum = parseInt(text()) || 1
      // The current value may have arrived first
      if (!root.known && currentFile.loaded) root.learn(root.current)
    }
  }

  FileView {
    id: currentFile
    path: root.backend === "backlight" ? "/sys/class/backlight/" + root.device + "/brightness" : ""
    blockLoading: true
    onLoaded: root.learn(parseInt(text()) || 0)
  }

  // The kernel announces every backlight change, so nothing is polled
  Process {
    running: root.backend === "backlight"
    command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
    stdout: SplitParser {
      onRead: data => { if (data.indexOf("change") >= 0) currentFile.reload() }
    }
  }

  // ---- Changing it ----------------------------------------------------------

  // Sliders send many values while dragging, so only the latest one is applied now and then.
  // ddcutil is slow (it talks to the monitor), so it waits longer and never runs twice at once.
  property real pending: -1

  Timer {
    id: apply
    interval: root.backend === "ddc" ? 300 : 60
    onTriggered: root.flush()
  }

  // Sets every monitor at the same time. $0 is the value, the rest are the bus numbers.
  Process {
    id: setProc
    onExited: if (root.pending >= 0) apply.start()
  }

  function flush() {
    if (pending < 0) return

    if (backend === "ddc") {
      if (setProc.running) {
        apply.start()
        return
      }
      const value = Math.round(pending / 100 * maximum)
      pending = -1
      setProc.command = [
        "sh", "-c",
        'v="$0"; for b in "$@"; do ddcutil --bus "$b" --noverify setvcp 10 "$v" & done; wait',
        String(value)
      ].concat(buses.map(b => String(b)))
      setProc.running = true
    } else {
      Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(pending) + "%"])
      pending = -1
      settle.restart()
    }
  }

  function setPercent(percent) {
    const p = Math.max(1, Math.min(100, percent))   // never go fully black
    current = p / 100 * maximum                      // update the UI right away
    pending = p
    if (!apply.running) apply.start()
  }

  function change(delta) {
    if (!known) { pendingDelta += delta; return }
    const before = value * 100
    setPercent(before + delta)
    if (Math.abs(value * 100 - before) < 0.01 && Osd.hud === "brightness") Osd.bumped()
    Osd.show("brightness")
  }
}
