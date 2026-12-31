import qs
import qs.services
import qs.components
import QtQuick

// The volume panel (content of its popout)
Item {
  id: root

  implicitWidth: 320
  implicitHeight: column.implicitHeight + 40

  // Which dropdown is open: "", "apps", "output" or "input". Only one at a time.
  property string openList: ""

  // Opened from the menu, Esc goes back to it
  Keys.onEscapePressed: Visibilities.back()

  Connections {
    id: opened1
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened1.onVolumeChanged)
    function onVolumeChanged() {
      if (!Visibilities.volume) return
      // fromMenu is set a moment after the panel opens, so look at it a moment later
      Qt.callLater(() => { if (Visibilities.fromMenu) root.forceActiveFocus() })
    }
  }

  // While the mouse is over the panel it stays open
  HoverHandler { id: hover }
  Binding { target: Osd; property: "hoveredVolume"; value: hover.hovered; restoreMode: Binding.RestoreNone }
  Component.onDestruction: Osd.hoveredVolume = false

  // Start closed every time the panel comes back
  Connections {
    id: opened2
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened2.onVolumeChanged)
    function onVolumeChanged() {
      if (Visibilities.volume) Mixer.refresh()
      else root.openList = ""
    }
  }

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
    spacing: 12

    PillSlider {
      width: parent.width
      icon: Icons.volume(Audio.volume, Audio.muted)
      label: "Volume"
      value: Audio.volume
      dim: Audio.muted
      valueText: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
      onMoved: v => Audio.setVolume(v)
      onIconClicked: Audio.toggleMute()   // click the icon to mute
    }

    // The volume of each program. It only exists while sound comes from more than one program
    // (Spotify and the browser, for example).
    AppMixer {
      width: parent.width
      visible: Mixer.available
      apps: Mixer.shown
      expanded: root.openList === "apps"
      onToggled: root.openList = root.openList === "apps" ? "" : "apps"
    }

    // Where the sound comes out: speakers, headphones...
    DeviceDropdown {
      width: parent.width
      visible: Audio.outputs.length > 0
      corner: Motion.panelInner(20, 10)
      title: "OUTPUT"
      devices: Audio.outputs
      current: Audio.sink
      expanded: root.openList === "output"
      onToggled: root.openList = root.openList === "output" ? "" : "output"
      onChosen: device => {
        Audio.setOutput(device)
        root.openList = ""
      }
    }

    // Where the sound comes in: the microphone
    DeviceDropdown {
      width: parent.width
      visible: Audio.inputs.length > 0
      corner: Motion.panelInner(20, 10)
      title: "INPUT"
      devices: Audio.inputs
      current: Audio.source
      expanded: root.openList === "input"
      onToggled: root.openList = root.openList === "input" ? "" : "input"
      onChosen: device => {
        Audio.setInput(device)
        root.openList = ""
      }
    }
  }
}
