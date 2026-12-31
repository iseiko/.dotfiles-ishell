import qs
import qs.components
pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// The keyboard layouts (the ones in `kb_layout` of your Hyprland config) and which is active.
//   read:   hyprctl -j devices
//   switch: hyprctl switchxkblayout all next      (or a number instead of "next")
Singleton {
  id: root

  // { index, code ("us"), variant, label ("US") }, in the order of kb_layout
  property var layouts: []
  property int current: 0
  property var catalog: ({})    // layout code -> full name ("us" -> "English (US)"), from xkb

  readonly property var active: current < layouts.length ? layouts[current] : null

  // "English (US)", or the code if xkb doesn't know it
  function nameOf(layout) {
    if (!layout) return ""
    const name = catalog[layout.code] || layout.code
    return layout.variant !== "" ? name + " - " + layout.variant : name
  }

  // ---- Full names, from the xkb database ----------------------------------------
  FileView {
    path: root.layouts.length > 1 ? "/usr/share/X11/xkb/rules/evdev.lst" : ""
    onLoaded: {
      const names = {}
      let inLayouts = false
      for (const line of text().split("\n")) {
        if (line.startsWith("!")) {
          inLayouts = /^!\s*layout\s*$/.test(line)
        } else if (inLayouts) {
          const m = line.match(/^\s*(\S+)\s+(.+)$/)
          if (m) names[m[1]] = m[2].trim()
        }
      }
      root.catalog = names
    }
  }

  // ---- Reading ------------------------------------------------------------------
  function parse(text) {
    let data
    try { data = JSON.parse(text) } catch (e) { return }

    // Hyprland also lists buttons and virtual devices as "keyboards": skip those
    const keyboards = (data.keyboards || []).filter(k => !/button|bus|virtual|ydotool|fcitx|dummy/i.test(k.name))
    const kb = keyboards.find(k => k.main) || keyboards[0]
    if (!kb) return

    const codes = (kb.layout || "").split(",").map(c => c.trim()).filter(c => c !== "")
    const variants = (kb.variant || "").split(",").map(v => v.trim())

    const list = codes.map((code, i) => {
      // kb_variant has one entry for each layout, or a single one for all of them
      const variant = variants.length === codes.length ? variants[i] : variants.length === 1 ? variants[0] : ""
      return { index: i, code: code, variant: variant, label: code.toUpperCase() }
    })

    // The index of the active layout. Older Hyprland versions only say its name, then it is
    // looked up in the xkb names.
    let index = 0
    if (typeof kb.active_layout_index === "number") {
      index = kb.active_layout_index
    } else {
      const found = list.findIndex(l => catalog[l.code] === kb.active_keymap)
      if (found >= 0) index = found
    }

    layouts = list
    current = Math.max(0, Math.min(index, list.length - 1))
  }

  Process {
    id: devicesProc
    command: ["hyprctl", "-j", "devices"]
    stdout: StdioCollector {
      onStreamFinished: root.parse(text)
    }
  }

  function refresh() {
    if (!devicesProc.running) devicesProc.running = true
  }

  Component.onCompleted: refresh()

  // Hyprland says when the layout changes (your Alt+Shift too) or the config is reloaded
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "activelayout" || event.name === "configreloaded") debounce.restart()
    }
  }
  Timer {
    id: debounce
    interval: 120
    onTriggered: root.refresh()
  }

  // ---- Switching (all keyboards at once) -------------------------------------------
  function next() {
    Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
    if (layouts.length > 0) current = (current + 1) % layouts.length   // show it right away
  }

  function select(index) {
    Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(index)])
    current = index
  }
}
