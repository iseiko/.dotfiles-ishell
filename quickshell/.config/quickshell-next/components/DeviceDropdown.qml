import qs
import qs.services
import qs.components
import QtQuick

// A box that shows the device in use and opens a list to choose another one.
// Whether it is open is decided by whoever uses it (`expanded`), so only one can be open at a time.
Item {
  id: root

  property string title: ""
  property var devices: []        // the audio nodes to choose from
  property var current: null      // the one in use
  property bool expanded: false
  property real corner: 10

  signal toggled()                // the box was clicked
  signal chosen(var device)       // a device was chosen

  width: parent ? parent.width : 280
  height: column.implicitHeight

  Column {
    id: column
    width: parent.width
    spacing: 6

    // The box
    Rectangle {
      width: parent.width
      height: 50
      radius: root.corner
      color: boxMouse.containsMouse || root.expanded ? Theme.overlay : Theme.surface
      Behavior on color { ColorAnimation { duration: 120 } }

      Column {
        anchors {
          left: parent.left; leftMargin: 14
          right: arrow.left; rightMargin: 8
          verticalCenter: parent.verticalCenter
        }
        spacing: 1

        Text {
          text: root.title
          color: Theme.muted
          font.pixelSize: 11
          font.bold: true
        }
        Text {
          width: parent.width
          text: Audio.nameOf(root.current)
          color: Theme.text
          font.pixelSize: 14
          elide: Text.ElideRight
        }
      }

      Glyph {
        id: arrow
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        name: Icons.chevronRight
        color: Theme.text
        size: 16
        rotation: root.expanded ? 90 : 0
        Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
      }

      MouseArea {
        id: boxMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
      }
    }

    // The list: it opens and closes by growing
    Item {
      width: parent.width
      height: root.expanded ? Math.min(list.contentHeight, 190) : 0
      opacity: root.expanded ? 1 : 0
      clip: true
      Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
      Behavior on opacity { NumberAnimation { duration: 180 } }

      ListView {
        id: list
        anchors.fill: parent
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.devices

        delegate: Rectangle {
          id: row
          required property var modelData

          readonly property bool inUse: modelData === root.current

          width: ListView.view.width
          height: 38
          radius: Motion.controlRadius
          color: rowMouse.containsMouse ? Theme.overlay : "transparent"

          Text {
            anchors {
              left: parent.left; leftMargin: 14
              right: dot.left; rightMargin: 8
              verticalCenter: parent.verticalCenter
            }
            text: Audio.nameOf(row.modelData)
            color: row.inUse ? Theme.accent : Theme.text
            font.pixelSize: 13
            font.bold: row.inUse
            elide: Text.ElideRight
          }

          // A dot marks the one in use
          Rectangle {
            id: dot
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            width: 8; height: 8; radius: 4
            color: Theme.accent
            visible: row.inUse
          }

          MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.chosen(row.modelData)
          }
        }
      }
    }
  }
}
