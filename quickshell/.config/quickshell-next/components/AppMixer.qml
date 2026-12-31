import qs
import qs.services
import qs.components
import QtQuick
import Quickshell

// A box that opens a list with a volume slider for each program that is playing sound.
// Whether it is open is decided by whoever uses it (`expanded`), so only one can be open at a time.
Item {
  id: root

  property var apps: []           // from Mixer.shown
  property bool expanded: false

  signal toggled()                // the box was clicked

  width: parent ? parent.width : 280
  height: column.implicitHeight

  Column {
    id: column
    width: parent.width
    spacing: 6

    // The box: it shows which programs are playing
    Rectangle {
      width: parent.width
      height: 50
      radius: Motion.panelInner(20, 10)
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
          text: "APPLICATIONS"
          color: Theme.muted
          font.pixelSize: 11
          font.bold: true
        }
        Text {
          width: parent.width
          text: root.apps.map(a => Mixer.label(a)).join(", ")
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
      height: root.expanded ? Math.min(list.contentHeight, 230) : 0
      opacity: root.expanded ? 1 : 0
      clip: true
      Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
      Behavior on opacity { NumberAnimation { duration: 180 } }

      ListView {
        id: list
        anchors.fill: parent
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds

        // objectProp keeps each row (and a slider being dragged) when the list refreshes
        model: ScriptModel {
          values: root.apps
          objectProp: "key"
        }

        delegate: Item {
          id: row
          required property var modelData

          // The program as it is right now (the row may be older than the list)
          readonly property var live: {
            for (const a of Mixer.apps) {
              if (a.key === modelData.key) return a
            }
            return modelData
          }
          readonly property real volume: live.volume
          readonly property bool muted: live.muted

          width: ListView.view.width
          height: 38

          // The program's icon (a note if it has none)
          Item {
            id: iconBox
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: 22; height: 22

            Image {
              id: appIcon
              anchors.fill: parent
              source: row.modelData.icon !== "" ? Quickshell.iconPath(row.modelData.icon, true) : ""
              sourceSize: Qt.size(44, 44)
              fillMode: Image.PreserveAspectFit
              visible: status === Image.Ready
            }
            Glyph {
              anchors.centerIn: parent
              visible: appIcon.status !== Image.Ready
              name: Icons.music
              color: Theme.muted
              size: 16
            }
          }

          OsdSlider {
            anchors {
              left: iconBox.right; leftMargin: 8
              right: parent.right
              verticalCenter: parent.verticalCenter
            }
            labelWidth: 76
            label: Mixer.label(row.modelData)
            value: row.volume
            dim: row.muted
            valueText: row.muted ? "Muted" : Math.round(row.volume * 100) + "%"
            onMoved: v => Mixer.setVolume(row.live, v)
            onLabelClicked: Mixer.toggleMute(row.live)   // click the name to mute
          }
        }
      }
    }
  }
}
