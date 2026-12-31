import qs
import qs.services
import QtQuick

// An on/off switch
Rectangle {
  id: root

  property bool checked: false
  signal toggled()

  width: 51
  height: 31
  radius: 15.5
  color: checked ? "#30d158" : "#39393d"
  Behavior on color { ColorAnimation { duration: 180 } }

  Rectangle {
    width: 27; height: 27; radius: 13.5
    y: 2
    x: root.checked ? root.width - width - 2 : 2
    color: "#ffffff"
    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()
  }
}
