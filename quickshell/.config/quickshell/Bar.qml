import Quickshell
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import QtQuick

// The bar: the bottom side of the frame. It has no background, the frame draws it.
Item {
  id: root

  // The lockscreen shows this same bar and lowers it. It turns the clock off, because there the
  // clock is a big one that leaves the bar by itself.
  property bool showClock: true

  // The album art and the text of the music icon: the music popup makes them fly up (MusicFlight.qml)
  readonly property Item musicArtItem: chipArt
  readonly property Item musicTitleItem: chipTitle

  readonly property var battery: UPower.displayDevice

  readonly property var btAdapter: Bluetooth.defaultAdapter
  readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)

  readonly property bool charging: battery.state === UPowerDeviceState.Charging
                                || battery.state === UPowerDeviceState.FullyCharged
  readonly property int batteryPercent: Math.round(battery.percentage * 100)
  readonly property string batteryLabel: {
    if (battery.state === UPowerDeviceState.FullyCharged) return "Battery - full"
    if (charging) return "Battery - charging"
    return "Battery - discharging"
  }

  // X position of the middle of the music chip, used to open the music popup right above it
  function musicCenter() {
    return musicChip.mapToItem(root, musicChip.width / 2, 0).x
  }

  // True while the special workspace (scratchpad) is open on the focused monitor.
  // Hyprland sends "activespecial>>NAME,MONITOR" when it opens, and an empty NAME when it closes.
  property bool specialOpen: false

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name !== "activespecial") return
      const args = event.parse(2)   // [workspace name, monitor name]
      const monitor = Hyprland.focusedMonitor
      if (monitor && args[1] !== monitor.name) return   // another screen, ignore
      root.specialOpen = args[0] !== ""
    }
  }

  // The special workspace may already be open when the shell starts
  Component.onCompleted: {
    const monitor = Hyprland.focusedMonitor
    const special = monitor && monitor.lastIpcObject ? monitor.lastIpcObject.specialWorkspace : null
    if (special && special.name) specialOpen = true
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  // LEFT: launcher button + workspaces + music
  Row {
    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 12 }
    spacing: 8

    Rectangle {
      width: 32; height: 28; radius: 8
      color: appMouse.containsMouse || Visibilities.launcher ? Theme.tint(0.32) : "transparent"

      Text {
        anchors.centerIn: parent
        text: Icons.apps
        color: Theme.accent
        font.pixelSize: 16
      }

      MouseArea {
        id: appMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Visibilities.toggle("launcher")
      }
    }

    // Workspace row (NEED TO ADD CLICKABLE WORKSPACE BUTTON)
    Row {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 4

      Repeater {
        model: 5   // workspaces 1-5

        delegate: Rectangle {
          required property int index
          readonly property int wsId: index + 1
          readonly property bool active: Hyprland.focusedWorkspace
                                      && Hyprland.focusedWorkspace.id === wsId

          width: 28; height: 28; radius: 8
          color: active ? Theme.accent : wsMouse.containsMouse ? Theme.tint(0.32) : "transparent"

          Text {
            anchors.centerIn: parent
            text: parent.active && root.specialOpen ? "S" : parent.wsId
            color: parent.active ? Theme.base : Theme.text
            font.pixelSize: 14
            font.bold: parent.active
          }

          MouseArea {
            id: wsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached(["hyprctl", "dispatch",
                                                'hl.dsp.focus({ workspace = "' + parent.wsId + '" })'])
          }
        }
      }
    }

    // Music chip: only visible while a media player exists, click opens the music popup
    Rectangle {
      id: musicChip
      visible: Media.player !== null
      height: 28; radius: 8
      width: chipRow.implicitWidth + 16
      color: musicMouse.containsMouse || Visibilities.music ? Theme.tint(0.32) : "transparent"

      Row {
        id: chipRow
        anchors.centerIn: parent
        spacing: 8

        // Album art thumbnail (falls back to a note icon)
        Item {
          id: chipArt
          anchors.verticalCenter: parent.verticalCenter
          width: 20; height: 20
          opacity: Media.flight > 0 ? 0 : 1   // out of the bar while it flies to the popup

          RoundedImage {
            anchors.fill: parent
            radius: 6
            source: Media.artUrl
            visible: status === Image.Ready
          }
          Text {
            anchors.centerIn: parent
            visible: Media.artUrl === ""
            text: Icons.music
            color: Theme.accent
            font.pixelSize: 16
          }
        }

        // Little equalizer, moves while playing
        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2
          height: 14

          Repeater {
            model: 3
            delegate: Rectangle {
              required property int index
              anchors.bottom: parent.bottom
              width: 3; radius: 1.5
              height: 4
              color: Theme.accent

              SequentialAnimation on height {
                running: Media.playing
                loops: Animation.Infinite
                NumberAnimation { to: 14; duration: 380 + index * 110; easing.type: Easing.InOutSine }
                NumberAnimation { to: 4;  duration: 380 + index * 110; easing.type: Easing.InOutSine }
              }
            }
          }
        }

        Text {
          id: chipTitle
          anchors.verticalCenter: parent.verticalCenter
          opacity: Media.flight > 0 ? 0 : 1
          width: Math.min(implicitWidth, 220)
          // The title in bold and the artist after it
          textFormat: Text.StyledText
          text: {
            const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
            return "<b>" + esc(Media.title) + "</b>" + (Media.artist !== "" ? " - " + esc(Media.artist) : "")
          }
          color: Theme.text
          font.pixelSize: 14
          elide: Text.ElideRight
        }
      }

      MouseArea {
        id: musicMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          Visibilities.musicAnchorX = root.musicCenter()
          Visibilities.toggle("music")
        }
      }
    }
  }

  // CENTER: time and date, click = open the calendar
  Rectangle {
    visible: root.showClock
    anchors.centerIn: parent
    height: 28
    radius: 8
    width: clockRow.implicitWidth + 24
    color: clockMouse.containsMouse || Visibilities.calendar ? Theme.tint(0.24) : "transparent"

    Row {
      id: clockRow
      anchors.centerIn: parent
      spacing: 12

      Text {
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: Theme.text
        font.pixelSize: 15
        font.bold: true
      }
      Text {
        text: Qt.formatDateTime(clock.date, "ddd, dd MMM yyyy")
        color: Theme.subtext
        font.pixelSize: 15
      }
    }

    MouseArea {
      id: clockMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Visibilities.toggle("calendar")
    }
  }

  // RIGHT: volume, battery and the logout button
  Row {
    anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 12 }
    spacing: 16

    // Apps running in the background (their tray icon). They only show while the app is running.
    // Click = go to the app (or open a window), right click = options (close, kill...).
    Repeater {
      model: SystemTray.items

      delegate: BarModule {
        id: trayModule
        required property var modelData

        visible: modelData.status !== Status.Passive
        imageSource: modelData.icon
        icon: modelData.icon === "" ? Icons.apps : ""
        label: modelData.tooltipTitle !== "" ? modelData.tooltipTitle
             : modelData.title !== "" ? modelData.title : modelData.id
        active: Visibilities.traymenu && Tray.current === modelData

        onClicked: button => {
          if (button === Qt.RightButton) {
            Tray.openMenu(modelData, trayModule.mapToItem(root, trayModule.width / 2, 0).x)
          } else {
            Tray.open(modelData)
          }
        }
      }
    }

    // Keyboard layout: click = the next layout, right click = the list of layouts.
    // Only shows when you have more than one layout.
    BarModule {
      visible: KbLayout.layouts.length > 1
      icon: Icons.named("keyboard")
      value: KbLayout.active ? KbLayout.active.label : ""
      label: KbLayout.active ? "Keyboard layout - " + KbLayout.nameOf(KbLayout.active) : "Keyboard layout"
      active: Visibilities.kblayout
      onClicked: button => {
        if (button === Qt.RightButton) Visibilities.toggle("kblayout")
        else KbLayout.next()
      }
    }

    // Wi-Fi: click = open the panel, right click = turn Wi-Fi on or off
    BarModule {
      icon: Wifi.wired && !Wifi.connected ? Icons.ethernet
          : !Wifi.enabled ? Icons.wifiOff
          : Wifi.connected ? Icons.wifi(Wifi.strength) : Icons.wifiNone
      iconColor: (Wifi.enabled && Wifi.connected) || Wifi.wired ? Theme.accent : Theme.muted
      label: Wifi.wired && !Wifi.connected ? "Ethernet"
           : !Wifi.enabled ? "Wi-Fi - off"
           : Wifi.connected ? "Wi-Fi - " + Wifi.ssid : "Wi-Fi - not connected"
      active: Visibilities.wifi
      onClicked: button => {
        if (button === Qt.RightButton) Wifi.setEnabled(!Wifi.enabled)
        else Visibilities.toggle("wifi")
      }
    }

    // Bluetooth: click = open the panel, right click = turn Bluetooth on or off.
    // Hidden when the computer has no Bluetooth adapter.
    BarModule {
      visible: root.btAdapter !== null
      icon: !root.btAdapter || !root.btAdapter.enabled ? Icons.bluetoothOff
          : root.btConnected.length > 0 ? Icons.bluetoothConnected : Icons.bluetooth
      iconColor: root.btAdapter && root.btAdapter.enabled ? Theme.accent : Theme.muted
      label: !root.btAdapter || !root.btAdapter.enabled ? "Bluetooth - off"
           : root.btConnected.length > 0 ? "Bluetooth - " + root.btConnected.map(d => d.name).join(", ")
           : "Bluetooth - on"
      active: Visibilities.bluetooth
      onClicked: button => {
        if (button === Qt.RightButton) root.btAdapter.enabled = !root.btAdapter.enabled
        else Visibilities.toggle("bluetooth")
      }
    }

    // Volume: click = open the panel, right click = mute, scroll = change
    BarModule {
      icon: Icons.volume(Audio.volume, Audio.muted)
      iconColor: Audio.muted ? Theme.muted : Theme.accent
      value: Audio.muted ? "" : Math.round(Audio.volume * 100) + "%"
      label: Audio.muted ? "Volume - muted" : "Volume"
      active: Visibilities.volume
      onClicked: button => {
        if (button === Qt.RightButton) Audio.toggleMute()
        else Osd.toggle("volume")
      }
      onScrolled: delta => Audio.changeVolume(delta > 0 ? 0.05 : -0.05)
    }

    // Brightness: click = open the panel, scroll = change. Hidden when there is no backlight.
    BarModule {
      visible: Brightness.available || Night.available || KbdLight.available
      icon: Icons.brightness(Brightness.available ? Brightness.value : 0.7)
      value: Brightness.available ? Math.round(Brightness.value * 100) + "%" : ""
      label: "Brightness"
      active: Visibilities.brightness
      onClicked: Osd.toggle("brightness")
      onScrolled: delta => Brightness.change(delta > 0 ? 5 : -5)
    }

    // Battery: click = open the battery panel (time left, power profile)
    BarModule {
      visible: root.battery.isPresent
      icon: Icons.battery(root.batteryPercent, root.charging)
      iconColor: !root.charging && root.batteryPercent <= 20 ? Theme.danger
               : root.charging ? Theme.success : Theme.accent
      value: root.batteryPercent + "%"
      valueColor: !root.charging && root.batteryPercent <= 20 ? Theme.danger : Theme.text
      label: root.batteryLabel
      active: Visibilities.battery
      onClicked: Visibilities.toggle("battery")
    }

    // Logout menu button
    Rectangle {
      width: 28; height: 28; radius: 8
      color: Qt.rgba(Theme.danger.r, Theme.danger.g, Theme.danger.b, pwrMouse.containsMouse || Visibilities.power ? 0.30 : 0)

      Text {
        anchors.centerIn: parent
        text: Icons.power
        color: Theme.danger
        font.pixelSize: 16
      }

      MouseArea {
        id: pwrMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Visibilities.toggle("power")
      }
    }
  }
}
