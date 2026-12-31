import QtQuick

// One of the two crossfading slots of a PageHost. The page only exists while the slot holds it.
Loader {
  id: slot

  property string name: ""
  property string file: ""
  property bool current: false
  property real fade: 0
  property real reveal: 1          // how open the panel is, 0..1
  property real maxWidth: 4000
  property real maxHeight: 4000

  readonly property Item page: item
  property real limitWidth: 0
  property real fixedWidth: 0       // set by the host for pages that span the bar
  readonly property real naturalWidth: item ? Math.min(item.implicitWidth, maxWidth) : 0
  readonly property real wantWidth: fixedWidth > 0 && item ? fixedWidth : limitWidth > 0 ? Math.min(naturalWidth, limitWidth) : naturalWidth
  readonly property real wantHeight: item ? Math.min(item.implicitHeight, maxHeight) : 0
  readonly property bool busy: item ? item.busy === true : false

  active: file !== ""
  source: file !== "" ? Qt.resolvedUrl("pages/" + file + ".qml") : ""

  width: wantWidth
  height: wantHeight
  enabled: current
  opacity: Motion.clamp01(fade) * reveal
  visible: opacity > 0.001 || current

  function show(n, f) {
    name = n
    file = f
    current = true
    Motion.springTo(slot, "fade", 1, 0.01)
  }

  function hide() {
    current = false
    Motion.springTo(slot, "fade", 0, 0.01)
    unload()
  }

  function clear() {
    Motion.snap(slot, "fade", 0)
    current = false
    name = ""
    file = ""
    limitWidth = 0
    fixedWidth = 0
  }

  function unload() {
    if (!current && file !== "" && fade <= 0.01 && !busy) clear()
  }

  onFadeChanged: if (fade <= 0.01) Qt.callLater(unload)
  onBusyChanged: if (!busy) Qt.callLater(unload)
}
