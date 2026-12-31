pragma Singleton

import Quickshell
import QtQuick

// Which page is open. One page at a time; "" means everything is closed.
Singleton {
  id: root

  property string page: ""

  // True while a page opened from the main menu is showing: Esc goes back to the menu
  property bool fromMenu: false
  property bool returningToMenu: false
  property var menuLevels: []        // submenu path, kept while the menu page is unloaded

  property real musicAnchorX: 0
  property real trayAnchorX: 0

  signal lockRequested()

  readonly property var names: ["launcher", "power", "picker", "music", "wifi", "bluetooth", "menu", "keybinds", "clipboard", "screenshot", "calendar", "traymenu", "battery", "kblayout", "volume", "brightness", "notifications", "settings"]
  readonly property var osdNames: ["volume", "brightness"]

  // Read-only views of `page`
  readonly property bool launcher: page === "launcher"
  readonly property bool power: page === "power"
  readonly property bool picker: page === "picker"
  readonly property bool music: page === "music"
  readonly property bool wifi: page === "wifi"
  readonly property bool bluetooth: page === "bluetooth"
  readonly property bool menu: page === "menu"
  readonly property bool keybinds: page === "keybinds"
  readonly property bool clipboard: page === "clipboard"
  readonly property bool screenshot: page === "screenshot"
  readonly property bool calendar: page === "calendar"
  readonly property bool traymenu: page === "traymenu"
  readonly property bool battery: page === "battery"
  readonly property bool kblayout: page === "kblayout"
  readonly property bool volume: page === "volume"
  readonly property bool brightness: page === "brightness"
  readonly property bool notifications: page === "notifications"
  readonly property bool settings: page === "settings"

  readonly property bool osd: osdNames.indexOf(page) >= 0
  // A page that takes the whole screen's input. Self-dismissing OSDs do not.
  readonly property bool any: page !== "" && (!osd || fromMenu)
  readonly property bool wantsKeyboard: any && page !== "music"

  function has(name) { return names.indexOf(name) >= 0 }

  function open(name) {
    if (!has(name)) return
    fromMenu = false
    page = name
  }

  function openFromMenu(name) {
    if (!has(name)) return
    page = name
    fromMenu = true
  }

  function toggle(name) {
    if (page === name) closeAll()
    else open(name)
  }

  function close(name) { if (page === name) closeAll() }

  function closeAll() {
    fromMenu = false
    page = ""
  }

  function back() {
    if (fromMenu) {
      returningToMenu = true
      open("menu")
    } else {
      closeAll()
    }
  }

  function lock() {
    closeAll()
    lockRequested()
  }
}
