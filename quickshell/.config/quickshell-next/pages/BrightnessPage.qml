import qs
import qs.services
import qs.components
import QtQuick

// The brightness panel, with the night light (content of its popout)
Item {
  id: root

  implicitWidth: 320
  implicitHeight: column.implicitHeight + 40

  property bool expanded: false   // the night light options are open

  // The quick choices of the night light
  readonly property var presets: [
    { name: "Soft",    kelvin: 5000 },
    { name: "Warm",    kelvin: 4000 },
    { name: "Evening", kelvin: 3200 },
    { name: "Candle",  kelvin: 2500 }
  ]

  // Opened from the menu, Esc goes back to it
  Keys.onEscapePressed: Visibilities.back()

  Connections {
    id: opened1
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened1.onBrightnessChanged)
    function onBrightnessChanged() {
      if (!Visibilities.brightness) return
      // fromMenu is set a moment after the panel opens, so look at it a moment later
      Qt.callLater(() => { if (Visibilities.fromMenu) root.forceActiveFocus() })
    }
  }

  // While the mouse is over the panel it stays open
  HoverHandler { id: hover }
  Binding { target: Osd; property: "hoveredBrightness"; value: hover.hovered; restoreMode: Binding.RestoreNone }
  Component.onDestruction: Osd.hoveredBrightness = false

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
    spacing: 14

    PillSlider {
      width: parent.width
      visible: Brightness.available
      icon: Icons.brightness(Brightness.value)
      label: "Brightness"
      value: Brightness.value
      valueText: Math.round(Brightness.value * 100) + "%"
      onMoved: v => Brightness.setPercent(v * 100)
    }

    // The keyboard backlight, if the keyboard has one
    Column {
      width: parent.width
      visible: KbdLight.available
      spacing: 8

      Text {
        text: "KEYBOARD BACKLIGHT"
        color: Theme.muted
        font.pixelSize: 11
        font.bold: true
      }
      KbdStages { width: parent.width }
    }

    // The night light: a switch, and an arrow that opens the options below it
    Item {
      width: parent.width
      height: 44
      visible: Night.available

      Column {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        spacing: 2

        Text {
          text: "Night light"
          color: Theme.text
          font.pixelSize: 14
        }
        Text {
          text: Night.active ? Night.temperature + "K" : "Off"
          color: Night.active ? Theme.accent : Theme.muted
          font.pixelSize: 12
        }
      }

      Row {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 10

        // The arrow
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: 32; height: 32; radius: Motion.controlRadius
          color: arrowMouse.containsMouse || root.expanded ? Theme.tint(0.32) : Theme.tint(0.16)

          Glyph {
            anchors.centerIn: parent
            name: Icons.chevronRight
            color: Theme.text
            size: 16
            rotation: root.expanded ? 90 : 0
            Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
          }
          MouseArea {
            id: arrowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
          }
        }

        SwitchButton {
          anchors.verticalCenter: parent.verticalCenter
          checked: Night.active
          onToggled: Night.toggle()
        }
      }
    }

    // The options: it opens and closes by growing
    Item {
      width: parent.width
      visible: Night.available
      height: root.expanded ? options.implicitHeight : 0
      opacity: root.expanded ? 1 : 0
      clip: true
      Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
      Behavior on opacity { NumberAnimation { duration: 180 } }

      Column {
        id: options
        width: parent.width
        spacing: 12

        // Quick choices
        Row {
          spacing: 6

          Repeater {
            model: root.presets

            delegate: Rectangle {
              id: chip
              required property var modelData

              readonly property bool current: Night.active && Math.abs(Night.temperature - modelData.kelvin) < 100

              width: (options.width - 18) / 4
              height: 46
              radius: Motion.controlRadius
              color: current ? Theme.accent : chipMouse.containsMouse ? Theme.tint(0.32) : Theme.tint(0.16)
              Behavior on color { ColorAnimation { duration: 120 } }

              Column {
                anchors.centerIn: parent
                spacing: 1

                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: chip.modelData.name
                  color: chip.current ? Theme.base : Theme.text
                  font.pixelSize: 12
                  font.bold: true
                }
                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: chip.modelData.kelvin + "K"
                  color: chip.current ? Theme.base : Theme.muted
                  font.pixelSize: 10
                }
              }

              MouseArea {
                id: chipMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Night.setTemperature(chip.modelData.kelvin)
              }
            }
          }
        }

        // Any temperature in between
        PillSlider {
          width: parent.width
          icon: Icons.named("moon")
          label: "Custom"
          value: Night.warmth
          dim: !Night.active
          valueText: Night.temperature + "K"
          onMoved: v => Night.setWarmth(v)
          onIconClicked: Night.toggle()   // click the moon to turn it on or off
        }
      }
    }

    // Nothing to control (a desktop whose monitor doesn't answer to ddcutil, and no hyprsunset)
    Text {
      width: parent.width
      visible: !Brightness.available && !Night.available && !KbdLight.available
      text: "No brightness control found"
      color: Theme.muted
      font.pixelSize: 14
    }
  }
}
