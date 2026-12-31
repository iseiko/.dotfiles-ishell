import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.services

// One transparent fullscreen window holding the frame, the bar and every page.
Scope {
  id: root

  // ---- Keep windows out from under the frame ---------------------------------
  component Zone: PanelWindow {
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    mask: Region {}
    implicitWidth: 1
    implicitHeight: 1
  }
  Zone { anchors.top: true;    exclusiveZone: Motion.barHeight }
  Zone { anchors.left: true;   exclusiveZone: Motion.border }
  Zone { anchors.right: true;  exclusiveZone: Motion.border }
  Zone { anchors.bottom: true; exclusiveZone: Motion.border }

  // ---- qs ipc call <target> <function> ---------------------------------------
  IpcHandler {
    target: "launcher"
    function toggle(): void { Visibilities.toggle("launcher") }
  }
  IpcHandler {
    target: "power"
    function toggle(): void { Visibilities.toggle("power") }
  }
  IpcHandler {
    target: "picker"
    function toggle(): void { Visibilities.toggle("picker") }
  }
  IpcHandler {
    target: "clipboard"
    function toggle(): void { Visibilities.toggle("clipboard") }
  }
  IpcHandler {
    target: "battery"
    function toggle(): void { Visibilities.toggle("battery") }
  }
  IpcHandler {
    target: "calendar"
    function toggle(): void { Visibilities.toggle("calendar") }
  }
  IpcHandler {
    target: "menu"
    function toggle(): void { Visibilities.toggle("menu") }
  }
  IpcHandler {
    target: "settings"
    function toggle(): void { Visibilities.toggle("settings") }
  }
  IpcHandler {
    target: "keybinds"
    function toggle(): void { Visibilities.toggle("keybinds") }
  }
  IpcHandler {
    target: "wifi"
    function toggle(): void { Visibilities.toggle("wifi") }
  }
  IpcHandler {
    target: "bluetooth"
    function toggle(): void { Visibilities.toggle("bluetooth") }
  }
  IpcHandler {
    target: "music"
    function toggle(): void { if (Media.player) Visibilities.toggle("music") }
    function playpause(): void { if (Media.player) Media.player.togglePlaying() }
    function next(): void { if (Media.player) Media.player.next() }
    function previous(): void { if (Media.player) Media.player.previous() }
  }
  IpcHandler {
    target: "screenshot"
    function show(path: string, mode: string): void { Screenshot.show(path, mode) }
  }
  IpcHandler {
    target: "notifications"
    function toggle(): void { Visibilities.toggle("notifications") }
    function dnd(): void { NotifStore.dnd = !NotifStore.dnd }
    function clear(): void { NotifStore.clearAll() }
  }
  IpcHandler {
    target: "osd"
    function show(): void { Osd.open("volume") }
    function showBrightness(): void { Osd.open("brightness") }
    function volumeUp(): void { Audio.changeVolume(0.05) }
    function volumeDown(): void { Audio.changeVolume(-0.05) }
    function volumeMute(): void { Audio.toggleMute() }
    function brightnessUp(): void { Brightness.change(5) }
    function brightnessDown(): void { Brightness.change(-5) }
    function kbdlightCycle(): void { KbdLight.cycle() }
    function nightToggle(): void { Night.toggle() }
  }
  // Frame pacing of the animations: `qs ipc call perf reset`, animate, `qs ipc call perf stats`
  IpcHandler {
    target: "perf"
    function reset(hz: int): void { Motion.resetStats(hz) }
    function stats(): string { return Motion.stats() }
    function close(): void { Visibilities.closeAll() }
  }

  // Services that must listen from the start. All others start on first use.
  readonly property var awake: [Osd, NotifStore, KbdLight]

  // ---- Input regions -----------------------------------------------------------
  Region { id: fullMask; width: win.width; height: win.height }
  Region {
    id: frameMask
    regions: [
      Region { width: win.width; height: Motion.barHeight },
      Region { width: Motion.border; height: win.height },
      Region { x: win.width - Motion.border; width: Motion.border; height: win.height },
      Region { y: win.height - Motion.border; width: win.width; height: Motion.border },
      // Target rectangles, so the input region is not resent on every animated frame
      Region {
        x: barHost.shown ? barHost.targetX : 0
        y: barHost.floorY
        width: barHost.shown ? barHost.targetW : 0
        height: barHost.shown ? barHost.targetH : 0
      },
      Region {
        x: notifHost.shown ? notifHost.targetX : 0
        y: notifHost.floorY - notifHost.targetH
        width: notifHost.shown ? notifHost.targetW : 0
        height: notifHost.shown ? notifHost.targetH : 0
      }
    ]
  }

  PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "ishell"
    WlrLayershell.keyboardFocus: Visibilities.wantsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Visibilities.any ? fullMask : frameMask

    Item {
      id: scene
      anchors.fill: parent

      Spring { id: leftSpring; to: bar.leftWidth }
      Spring { id: centerSpring; to: bar.centerWidth }
      Spring { id: rightSpring; to: bar.rightWidth }

      ChromeShape {
        anchors.fill: parent
        leftW: leftSpring.value
        centerW: centerSpring.value
        rightW: rightSpring.value
        notchX: barHost.notchX
        notchW: barHost.notchW
        notchH: barHost.notchH
        cornerness: barHost.cornerness
        bridge: barHost.home === "span" && barHost.shown
        notifW: notifHost.notchW
        notifH: notifHost.notchH
        osdX: indicator.osdX
        osdW: indicator.osdW
        osdH: indicator.osdH
      }

      OsdIndicator {
        id: indicator
        sceneWidth: scene.width
        islandWidth: bar.rightWidth
      }

      MouseArea {
        anchors.fill: parent
        enabled: Visibilities.any
        onClicked: Visibilities.closeAll()
      }

      PageHost {
        id: barHost
        page: Visibilities.notifications ? "" : Visibilities.page
        sceneWidth: scene.width
        sceneHeight: scene.height
        restW: bar.centerWidth
        restRightW: bar.rightWidth
        restLeftW: bar.leftWidth
        pages: ({
          wifi: { file: "WifiPage", corner: true },
          bluetooth: { file: "BluetoothPage", corner: true },
          volume: { file: "VolumePage", corner: true },
          brightness: { file: "BrightnessPage", corner: true },
          power: { file: "PowerPage", corner: true },
          battery: { file: "BatteryPage", corner: true },
          kblayout: { file: "KbLayoutPage", corner: true },
          traymenu: { file: "TrayMenuPage", corner: true },
          launcher: { file: "LauncherPage" },
          menu: { file: "MenuPage" },
          clipboard: { file: "ClipboardPage" },
          keybinds: { file: "KeybindsPage" },
          screenshot: { file: "ScreenshotPage" },
          calendar: { file: "CalendarPage" },
          picker: { file: "WallpaperPage", span: true },
          settings: { file: "SettingsPage" },
          music: { file: "MusicPage", anchor: true }
        })
      }

      // Toasts and the notification center share the notch in the bottom-right corner
      PageHost {
        id: notifHost
        opposite: true
        page: Visibilities.notifications ? "notifications" : NotifStore.toasting.length > 0 ? "toasts" : ""
        sceneWidth: scene.width
        sceneHeight: scene.height
        pages: ({
          notifications: { file: "NotificationsPage" },
          toasts: { file: "ToastsPage" }
        })
      }

      // Resting the pointer in the bottom-right corner of the frame opens the notification center
      Item {
        id: hotspot
        readonly property bool hot: hoverEdge.hovered || hoverRight.hovered
        Item { x: scene.width - 120; y: scene.height - Motion.border; width: 120; height: Motion.border; HoverHandler { id: hoverEdge } }
        Item { x: scene.width - Motion.border; y: scene.height - 120; width: Motion.border; height: 120; HoverHandler { id: hoverRight } }
        onHotChanged: {
          if (hot && !Visibilities.any) hoverTimer.restart()
          else hoverTimer.stop()
        }
        Timer {
          id: hoverTimer
          interval: 350
          onTriggered: if (!Visibilities.any) Visibilities.open("notifications")
        }
      }

      Bar {
        id: bar
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: Motion.barHeight
      }

      Loader {
        id: flight
        anchors.fill: parent
        property bool flying: false
        readonly property bool wanted: Visibilities.music
        onWantedChanged: if (wanted) flying = true
        active: flying
        sourceComponent: MusicFlight {
          readonly property var music: Visibilities.music && barHost.content && barHost.content.artTarget ? barHost.content : null
          active: Visibilities.music
          panel: barHost
          chipArt: bar.musicArtItem
          chipTitle: bar.musicTitleItem
          chipWave: bar.musicWaveItem
          targetArt: music ? music.artTarget : null
          targetTitle: music ? music.titleTarget : null
          targetWave: music ? music.waveTarget : null
          onLanded: if (!Visibilities.music) flight.flying = false
        }
      }
    }
  }
}
