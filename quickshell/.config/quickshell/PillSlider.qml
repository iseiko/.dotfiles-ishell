import QtQuick
import QtQuick.Effects

// A big pill slider, like the controls of iOS: a dark track, a light fill that grows over it, and
// the icon, the name and the value written on top. The writing is drawn twice, light over the dark
// track and dark over the light fill, so it can be read on both.
Item {
  id: root

  property string icon: ""
  property string label: ""
  property string valueText: ""
  property real value: 0          // 0 to 1
  property bool dim: false        // the fill turns gray (muted)

  signal moved(real value)        // you dragged or clicked the slider
  signal iconClicked()            // you clicked the icon (to mute, for example)

  implicitWidth: 280
  implicitHeight: 48

  property bool dragging: false
  property real dragValue: 0
  readonly property real shown: Math.max(0, Math.min(1, dragging ? dragValue : value))

  // What is written inside the pill. `ink` is its color.
  component Face: Item {
    property color ink: "#ffffff"

    Text {
      id: glyph
      x: 17
      anchors.verticalCenter: parent.verticalCenter
      text: root.icon
      color: parent.ink
      font.pixelSize: 21
    }
    Text {
      anchors { left: glyph.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
      text: root.label.toUpperCase()
      color: parent.ink
      font.pixelSize: 13
      font.bold: true
      font.letterSpacing: 0.6
    }
    Text {
      anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
      text: root.valueText
      color: parent.ink
      font.pixelSize: 14
      font.bold: true
    }
  }

  // The dark track
  Rectangle {
    id: pill
    anchors.fill: parent
    radius: height / 2
    color: Theme.overlay
  }

  // The fill and the writing. All of it is cut to the shape of the pill (the mask below), so a small
  // value follows the curved end of the pill instead of sticking out of it as a thin bar.
  Item {
    anchors.fill: parent
    layer.enabled: true
    layer.effect: MultiEffect {
      maskEnabled: true
      maskSource: pillMask
    }

    // The fill: a plain rectangle, flat on the right
    Rectangle {
      id: fill
      height: parent.height
      width: parent.width * root.shown
      color: root.dim ? Theme.muted : "#f2f2f7"
      Behavior on color { ColorAnimation { duration: 140 } }
    }

    // The writing over the dark track
    Face { anchors.fill: parent; ink: "#ffffff" }

    // The same writing in dark, shown only over the fill
    Item {
      width: fill.width
      height: parent.height
      clip: true

      Face { width: pill.width; height: pill.height; ink: "#000000" }
    }
  }

  // The shape of the pill, only used to cut the fill
  Item {
    id: pillMask
    anchors.fill: parent
    layer.enabled: true
    visible: false

    Rectangle {
      anchors.fill: parent
      radius: height / 2
    }
  }

  // Drag anywhere on the pill to change the value
  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor

    function at(x) { return Math.max(0, Math.min(1, x / width)) }

    onPressed: mouse => {
      root.dragging = true
      root.dragValue = at(mouse.x)
      root.moved(root.dragValue)
    }
    onPositionChanged: mouse => {
      if (!root.dragging) return
      root.dragValue = at(mouse.x)
      root.moved(root.dragValue)
    }
    onReleased: root.dragging = false
    onCanceled: root.dragging = false
  }

  // The icon is a button of its own (it mutes, for example)
  MouseArea {
    width: 52
    height: parent.height
    cursorShape: Qt.PointingHandCursor
    onClicked: root.iconClicked()
  }
}
