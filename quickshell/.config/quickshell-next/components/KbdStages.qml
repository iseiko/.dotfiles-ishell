import qs
import qs.services
import QtQuick

// The keyboard backlight as a few stages to click on: off, 50%, 100%
Item {
  id: root
  height: 38

  Row {
    id: row
    anchors.fill: parent
    spacing: 6

    Repeater {
      model: KbdLight.stages

      delegate: Rectangle {
        id: chip
        required property var modelData
        required property int index

        readonly property bool current: index === KbdLight.stage

        width: (row.width - row.spacing * (KbdLight.stages.length - 1)) / KbdLight.stages.length
        height: row.height
        radius: Motion.controlRadius
        color: current ? Theme.accent : chipMouse.containsMouse ? Theme.tint(0.32) : Theme.tint(0.16)
        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
          anchors.centerIn: parent
          text: chip.modelData.name
          color: chip.current ? Theme.base : Theme.text
          font.pixelSize: 13
          font.bold: true
        }

        MouseArea {
          id: chipMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: KbdLight.set(chip.modelData.level)
        }
      }
    }
  }
}
