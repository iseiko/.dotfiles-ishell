import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick

// Session lock. At rest this is only the controller; LockView is created when the screen locks.
Scope {
  id: root
  property string buffer: ""
  property string status: ""
  property bool checking: false
  property bool closing: false
  property bool matched: false
  property bool missed: false
  property bool rejected: false
  property string wallpaperPath: ""
  property string avatarPath: ""
  property string userName: Quickshell.env("USER") || ""
  property double checkStarted: 0
  property var pendingResult: null

  // Same picture Settings uses, then the account icon, then initials on the lock.
  Process {
    id: faceProc
    command: ["sh", "-c",
      'state="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/profile-picture"; '
      + 'if [ -r "$state" ]; then path=$(cat "$state"); path=${path#file://}; '
      + 'if [ -f "$path" ]; then printf "%s\\n" "$path"; exit 0; fi; fi; '
      + 'if [ -f "$HOME/.face" ]; then printf "%s\\n" "$HOME/.face"; exit 0; fi; '
      + 'if [ -f "/var/lib/AccountsService/icons/$USER" ]; then printf "%s\\n" "/var/lib/AccountsService/icons/$USER"; fi']
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim()
        root.avatarPath = path === "" ? "" : (path.indexOf("file:") === 0 ? path : "file://" + path)
      }
    }
  }

  Component.onCompleted: faceProc.running = true

  Process {
    id: wallProc
    command: ["awww", "query", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const data = JSON.parse(this.text)
          const outputs = data[""] || []
          if (outputs.length > 0 && outputs[0].displaying && outputs[0].displaying.image)
            root.wallpaperPath = "file://" + outputs[0].displaying.image
        } catch (e) {
          console.warn("Failed to parse awww output:", e)
        }
      }
    }
  }

  function lock() {
    buffer = ""
    status = ""
    checking = false
    closing = false
    matched = false
    missed = false
    rejected = false
    pendingResult = null
    settleTimer.stop()
    matchTimer.stop()
    unlockTimer.stop()
    standbyTimer.stop()
    wallProc.running = true
    faceProc.running = true
    sessionLock.locked = true
  }

  function finishUnlock() {
    sessionLock.locked = false
    closing = false
    matched = false
  }

  // A PAM answer can land in a few frames. Hold the ring long enough to see it turn.
  function settle() {
    const result = pendingResult
    pendingResult = null
    buffer = ""
    if (result === PamResult.Success) {
      checking = false
      rejected = false
      matched = true
      matchTimer.restart()
    } else {
      // Keep the grown red check up long enough to read, then fold the notch back.
      missed = true
      rejected = true
      status = "Wrong password"
      checking = false
      standbyTimer.restart()
    }
  }

  // Fold the checking notch away and drop the password field. The lock stays red
  // until the next attempt, so the idle screen still shows that the last try failed.
  function returnToStandby() {
    standbyTimer.stop()
    missed = false
    checking = false
    if (status !== "") status = ""
  }

  function clearReject() {
    rejected = false
  }

  IpcHandler {
    target: "lock"
    function lock(): void { root.lock() }
  }
  Connections {
    target: Visibilities
    function onLockRequested() { root.lock() }
  }

  PamContext {
    id: pam
    configDirectory: "pam"
    config: "password.conf"

    onPamMessage: if (responseRequired) respond(root.buffer)

    onCompleted: result => {
      root.pendingResult = result
      const wait = Math.max(0, 280 - (Date.now() - root.checkStarted))
      if (wait > 16) {
        settleTimer.interval = wait
        settleTimer.restart()
      } else {
        root.settle()
      }
    }
    onError: error => {
      settleTimer.stop()
      root.pendingResult = null
      root.checking = false
      root.buffer = ""
      root.status = "Authentication unavailable"
    }
  }

  Timer {
    id: settleTimer
    onTriggered: root.settle()
  }
  Timer {
    id: matchTimer
    interval: 280
    onTriggered: {
      // Ring has closed and the padlock is open; now let the lock screen go
      root.closing = true
      unlockTimer.restart()
    }
  }
  Timer {
    id: standbyTimer
    interval: 1600
    onTriggered: root.returnToStandby()
  }
  Timer {
    id: unlockTimer
    interval: 560
    onTriggered: root.finishUnlock()
  }

  function submit() {
    if (checking || closing || matched || buffer === "") return
    standbyTimer.stop()
    checking = true
    matched = false
    missed = false
    rejected = false
    status = ""
    checkStarted = Date.now()
    if (!pam.start()) {
      checking = false
      buffer = ""
      status = "Authentication unavailable"
    }
  }

  WlSessionLock {
    id: sessionLock
    WlSessionLockSurface {
      color: Theme.base
      LockView { anchors.fill: parent; lock: root }
    }
  }
}
