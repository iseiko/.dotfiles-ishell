pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property int border: Motion.border
  readonly property int barHeight: Motion.barHeight
  readonly property int rounding: Motion.rounding
  readonly property int popoutRounding: Motion.panelRadius
  readonly property int windowRadius: Motion.windowRadius

  // true:  solid iOS look, black base and gray groups, with the accent of the wallpaper
  // false: every color from the wallpaper (colors.json, written by matugen)
  readonly property bool ios: true

  readonly property color accent:  adapter.accent
  readonly property color base:    ios ? "#000000" : adapter.base
  readonly property color surface: ios ? "#1c1c1e" : adapter.surface
  readonly property color overlay: ios ? "#2c2c2e" : adapter.overlay
  readonly property color text:    ios ? "#ffffff" : adapter.text
  readonly property color subtext: ios ? "#98989f" : adapter.subtext
  readonly property color muted:   ios ? "#636366" : adapter.muted
  readonly property color danger:  ios ? "#ff453a" : adapter.danger
  readonly property color success: ios ? "#30d158" : adapter.success

  function tint(amount) {
    return Qt.rgba(1, 1, 1, amount * 0.7)
  }

  FileView {
    // matugen writes here (see matugen/config.toml)
    path: Quickshell.env("HOME") + "/.config/quickshell/colors.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()

    adapter: JsonAdapter {
      id: adapter
      property string base:    "#1e1e2e"
      property string surface: "#313244"
      property string overlay: "#45475a"
      property string text:    "#cdd6f4"
      property string subtext: "#a6adc8"
      property string muted:   "#6c7086"
      property string accent:  "#89b4fa"
      property string danger:  "#f38ba8"
      property string success: "#a6e3a1"
    }
  }
}
