import QtQuick

// The keyboard backlight panel (content of its popout)
Item {
  id: root

  implicitWidth: 320
  implicitHeight: column.implicitHeight + 40

  // While the mouse is over the panel it stays open
  HoverHandler { id: hover }
  Binding { target: Osd; property: "hoveredKbdlight"; value: hover.hovered }

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
    spacing: 14

    Item {
      width: parent.width
      height: 22

      Text {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: Icons.named("keyboard") + "  Keyboard backlight"
        color: Theme.text
        font.pixelSize: 14
      }
      Text {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: KbdLight.stages[KbdLight.stage].name
        color: KbdLight.stage === 0 ? Theme.muted : Theme.accent
        font.pixelSize: 13
        font.bold: true
      }
    }

    KbdStages { width: parent.width }
  }
}
