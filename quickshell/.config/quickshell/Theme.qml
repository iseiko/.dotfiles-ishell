pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  // ---- Layout of the frame --------------------------------------------------
  readonly property int border: 10          // thickness of the frame on the top, left and right
  readonly property int barHeight: 40       // the bar is the bottom side of the frame
  readonly property int rounding: 24        // roundness of the screen's inner corners
  readonly property int popoutRounding: 30  // roundness of the popups' top corners
  // How long a popup takes to open and close. The curve is the same everywhere: a strong start and a
  // long, soft landing, which is what the iOS home screen does when an app opens.
  readonly property int openTime: 560
  readonly property int closeTime: 360

  readonly property int fillet: 40          // size of the concave curve where a popup meets the bar: bigger = the frame "swells" more smoothly around a popup

  // ---- Colors -----------------------------------------------------------------
  // true:  the look of iOS before the glass effect. A real black background, gray groups on top
  //        of it, white text, and buttons in the accent color of your wallpaper.
  // false: every color from the wallpaper (colors.json, written by matugen), as it was before.
  readonly property bool ios: true

  // The accent always comes from your wallpaper
  readonly property color accent:  adapter.accent

  readonly property color base:    ios ? "#000000" : adapter.base     // the frame, the bar, the popups
  readonly property color surface: ios ? "#1c1c1e" : adapter.surface  // boxes and rows
  readonly property color overlay: ios ? "#2c2c2e" : adapter.overlay  // hover, tracks, key caps
  readonly property color text:    ios ? "#ffffff" : adapter.text
  readonly property color subtext: ios ? "#98989f" : adapter.subtext
  readonly property color muted:   ios ? "#636366" : adapter.muted
  readonly property color danger:  ios ? "#ff453a" : adapter.danger
  readonly property color success: ios ? "#30d158" : adapter.success

  // The background of a button: a light gray, see-through, over the black. The theme color is kept for
  // the icons and the writing, and for what is selected, so it only marks what matters.
  function tint(amount) {
    return Qt.rgba(1, 1, 1, amount * 0.7)
  }

  FileView {
    path: Quickshell.env("HOME") + "/.config/quickshell/colors.json"
    watchChanges: true
    onFileChanged: reload()

    adapter: JsonAdapter {
      id: adapter
      // These defaults are used if the file is missing or a key is absent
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
