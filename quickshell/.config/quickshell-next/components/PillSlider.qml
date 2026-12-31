import qs
import qs.services
import qs.components
import QtQuick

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
  implicitHeight: 52

  property bool dragging: false
  property real dragValue: 0
  readonly property real shown: Math.max(0, Math.min(1, dragging ? dragValue : value))

  // What is written inside the pill. `ink` is its color.
  component Face: Item {
    property color ink: "#ffffff"

    Glyph {
      id: glyph
      x: 16
      anchors.verticalCenter: parent.verticalCenter
      name: root.icon
      color: parent.ink
      size: 22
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

  // Follows the shared spring, except under the finger
  Spring { id: glide; to: root.shown }
  readonly property real level: dragging ? shown : Math.max(0, Math.min(1, glide.value))

  // Track and fill in one shader pass: a small value follows the curved end of the pill
  ShaderEffect {
    id: pill
    anchors.fill: parent
    fragmentShader: "../shaders/pill.frag.qsb"
    property vector2d size: Qt.vector2d(Math.max(1, width), Math.max(1, height))
    property real fill: root.level
    property color track: "#3a3a3c"
    property color ink: root.dim ? Theme.muted : "#f5f5f7"
  }

  Face { anchors.fill: parent; ink: "#ffffff" }

  // The same writing in dark, shown only over the fill
  Item {
    width: parent.width * root.level
    height: parent.height
    clip: true
    Face { width: pill.width; height: pill.height; ink: "#000000" }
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
