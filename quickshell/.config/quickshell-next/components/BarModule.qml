import qs
import qs.services
import qs.components
import QtQuick

// A small button for the bar: an icon, an optional value, and a label that shows on hover
Rectangle {
  id: root

  property string icon: ""
  property string imageSource: ""  // an image to show instead of the icon (an app's own icon)
  property string value: ""        // shown next to the icon, e.g. "45%"
  property string label: ""        // shown below the bar while the mouse is over it
  property color iconColor: Theme.accent
  property color valueColor: Theme.text
  property bool active: false      // draws it highlighted (e.g. while its popup is open)
  property bool clickable: true

  signal clicked(int button)       // Qt.LeftButton, Qt.RightButton...
  signal scrolled(real delta)      // positive = scrolled up

  height: 28
  radius: Motion.controlRadius
  width: row.implicitWidth + 16
  color: area.containsMouse && clickable || active ? Theme.tint(0.32) : "transparent"

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 6

    Image {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.imageSource !== ""
      width: 18
      height: 18
      source: root.imageSource
      sourceSize: Qt.size(36, 36)
      fillMode: Image.PreserveAspectFit
    }
    Glyph {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.imageSource === ""
      name: root.icon
      color: root.iconColor
      size: 16
    }
    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.value !== ""
      text: root.value
      color: root.valueColor
      font.pixelSize: 14
    }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: mouse => root.clicked(mouse.button)
    onWheel: wheel => root.scrolled(wheel.angleDelta.y)
  }

  // The hover label, drawn just below the bar
  Rectangle {
    visible: opacity > 0
    opacity: area.containsMouse && root.label !== "" ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 120 } }

    x: (root.width - width) / 2
    y: root.height + 14
    width: tipText.implicitWidth + 20
    height: tipText.implicitHeight + 12
    radius: Motion.controlRadius
    color: Theme.surface
    border.width: 1
    border.color: Theme.overlay

    Text {
      id: tipText
      anchors.centerIn: parent
      text: root.label
      color: Theme.text
      font.pixelSize: 13
    }
  }
}
