import qs
import qs.services
import qs.components
import QtQuick
import Quickshell.Services.UPower

// The battery panel (content of its popout): how long it lasts, and the power profile
Item {
  id: root

  implicitWidth: 340
  implicitHeight: column.implicitHeight + 40

  readonly property var device: UPower.displayDevice
  readonly property bool charging: device.state === UPowerDeviceState.Charging
  readonly property bool full: device.state === UPowerDeviceState.FullyCharged
  readonly property int percent: Math.round(device.percentage * 100)
  readonly property bool low: !charging && !full && percent <= 20
  readonly property color accentColor: low ? Theme.danger : charging || full ? Theme.success : Theme.accent

  // 8130 seconds -> "2 h 15 min"
  function duration(seconds) {
    const minutes = Math.round(seconds / 60)
    if (minutes < 1) return "less than a minute"
    const h = Math.floor(minutes / 60)
    const m = minutes % 60
    if (h === 0) return m + " min"
    return m === 0 ? h + " h" : h + " h " + m + " min"
  }

  // What UPower estimates. It needs a minute or two after you plug or unplug the charger.
  readonly property string estimate: {
    if (full) return "Fully charged"
    if (charging) return device.timeToFull > 0 ? duration(device.timeToFull) + " until full" : "Estimating..."
    return device.timeToEmpty > 0 ? duration(device.timeToEmpty) + " left" : "Estimating..."
  }

  readonly property string stateText: full ? "Fully charged" : charging ? "Charging" : "On battery"

  Keys.onEscapePressed: Visibilities.back()

  // Every time it opens: read the profile again, and take the keyboard (for Esc)
  Connections {
    id: opened1
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened1.onBatteryChanged)
    function onBatteryChanged() {
      if (!Visibilities.battery) return
      Power.refresh()
      Qt.callLater(() => root.forceActiveFocus())
    }
  }

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
    spacing: 14

    // The charge and how long it lasts
    Row {
      spacing: 14

      Glyph {
        anchors.verticalCenter: parent.verticalCenter
        name: Icons.battery(root.percent, root.charging)
        color: root.accentColor
        size: 36
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
          text: root.estimate
          color: Theme.text
          font.pixelSize: 20
          font.bold: true
        }
        Text {
          text: root.percent + "%  -  " + root.stateText
          color: Theme.subtext
          font.pixelSize: 13
        }
      }
    }

    // The charge as a bar
    Rectangle {
      width: parent.width
      height: 8
      radius: 4
      color: Theme.overlay

      Rectangle {
        width: parent.width * Math.max(0, Math.min(1, root.device.percentage))
        height: parent.height
        radius: parent.radius
        color: root.accentColor
        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
      }
    }

    // Details
    Column {
      width: parent.width
      spacing: 6

      Item {
        width: parent.width
        height: 20
        visible: Math.abs(root.device.changeRate) > 0.05

        Text {
          anchors.left: parent.left
          text: root.charging ? "Charging at" : "Using"
          color: Theme.muted
          font.pixelSize: 13
        }
        Text {
          anchors.right: parent.right
          text: Math.abs(root.device.changeRate).toFixed(1) + " W"
          color: Theme.text
          font.pixelSize: 13
        }
      }

      Item {
        width: parent.width
        height: 20
        visible: root.device.energyCapacity > 0

        Text {
          anchors.left: parent.left
          text: "Energy"
          color: Theme.muted
          font.pixelSize: 13
        }
        Text {
          anchors.right: parent.right
          text: root.device.energy.toFixed(1) + " of " + root.device.energyCapacity.toFixed(1) + " Wh"
          color: Theme.text
          font.pixelSize: 13
        }
      }

      Item {
        width: parent.width
        height: 20
        visible: root.device.healthSupported

        Text {
          anchors.left: parent.left
          text: "Battery health"
          color: Theme.muted
          font.pixelSize: 13
        }
        Text {
          anchors.right: parent.right
          text: Math.round(root.device.healthPercentage) + "%"
          color: Theme.text
          font.pixelSize: 13
        }
      }
    }

    // ---- Power profile (TLP) ----
    Text {
      topPadding: 4
      text: "POWER PROFILE"
      color: Theme.muted
      font.pixelSize: 11
      font.bold: true
    }

    Repeater {
      model: Power.profiles

      delegate: Rectangle {
        id: option
        required property var modelData

        readonly property bool selected: Power.current === modelData.id

        width: column.width
        height: 52
        radius: Motion.panelInner(20, Motion.controlRadius)
        visible: Power.available
        color: selected ? Theme.overlay : optionMouse.containsMouse ? Theme.surface : "transparent"
        border.width: selected ? 1 : 0
        border.color: Theme.accent
        Behavior on color { ColorAnimation { duration: 120 } }

        Column {
          anchors {
            left: parent.left; leftMargin: 14
            right: dot.left; rightMargin: 8
            verticalCenter: parent.verticalCenter
          }
          spacing: 1

          Text {
            text: option.modelData.name
            color: option.selected ? Theme.accent : Theme.text
            font.pixelSize: 14
            font.bold: option.selected
          }
          Text {
            text: option.modelData.detail
            color: Theme.muted
            font.pixelSize: 12
          }
        }

        // A dot marks the profile in use
        Rectangle {
          id: dot
          anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
          width: 10; height: 10; radius: 5
          color: Theme.accent
          visible: option.selected
        }

        MouseArea {
          id: optionMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Power.set(option.modelData.id)
        }
      }
    }

    // tlpctl didn't answer
    Text {
      width: parent.width
      visible: !Power.available
      text: "Power profiles need TLP 1.9 or newer with its profile service running:\nsudo systemctl enable --now tlp-pd"
      color: Theme.muted
      font.pixelSize: 12
      wrapMode: Text.Wrap
    }
  }
}
