import qs
import qs.services
import qs.components
import QtQuick

Item {
  id: root

  property string title: ""
  property string key: ""
  property var options: []
  property string selected: ""
  property bool expanded: false

  signal chosen(string value)
  signal toggleRequested(string key)

  implicitHeight: expanded ? 56 + Math.min(options.length * 38, 152) : 50
  height: implicitHeight
  Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

  Rectangle {
    width: parent.width
    height: 50
    radius: 10
    color: root.expanded ? Theme.overlay : Theme.surface
    Text {
      anchors { left: parent.left; top: parent.top; leftMargin: 12; topMargin: 7 }
      text: root.title
      color: Theme.muted
      font.pixelSize: 11
      font.bold: true
    }
    Text {
      anchors { left: parent.left; right: arrow.left; bottom: parent.bottom; leftMargin: 12; rightMargin: 6; bottomMargin: 7 }
      text: root.selected || "Unavailable"
      color: Theme.text
      font.pixelSize: 14
      elide: Text.ElideRight
    }
    Glyph {
      id: arrow
      anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 12 }
      name: Icons.chevronRight
      color: Theme.text
      size: 14
      rotation: root.expanded ? 90 : 0
      Behavior on rotation { NumberAnimation { duration: 160 } }
    }
    MouseArea {
      anchors.fill: parent
      enabled: root.options.length > 0
      cursorShape: Qt.PointingHandCursor
      onClicked: root.toggleRequested(root.key)
    }
  }

  ListView {
    id: optionList
    x: 0
    y: 56
    width: parent.width
    height: root.expanded ? Math.min(contentHeight, 152) : 0
    clip: true
    visible: root.expanded
    model: root.options
    boundsBehavior: Flickable.StopAtBounds
    delegate: Rectangle {
      required property string modelData
      width: optionList.width
      height: 38
      radius: Motion.controlRadius
      color: modelData === root.selected ? Theme.tint(0.2)
           : optionMouse.containsMouse ? Theme.overlay : "transparent"
      Text {
        anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
        verticalAlignment: Text.AlignVCenter
        text: modelData
        color: modelData === root.selected ? Theme.accent : Theme.text
        font.pixelSize: 14
      }
      MouseArea {
        id: optionMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.chosen(modelData)
      }
    }
  }
}
