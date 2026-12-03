pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// The default audio output. The bar and the volume/brightness panel both use it.
Singleton {
  id: root

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property bool available: (sink && sink.audio) ? true : false
  readonly property real volume: (sink && sink.audio) ? sink.audio.volume : 0
  readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false

  // The microphone (input) in use
  readonly property var source: Pipewire.defaultAudioSource

  // Every real audio device (a program playing sound is not a device).
  // Outputs are speakers and headphones, inputs are microphones.
  readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
  readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)

  // A name a person can read
  function nameOf(node) {
    if (!node) return "No device"
    return node.description || node.nickname || node.name
  }

  // Makes a device the default one. Pipewire remembers it, so it is still the one next time.
  function setOutput(node) { Pipewire.preferredDefaultAudioSink = node }
  function setInput(node) { Pipewire.preferredDefaultAudioSource = node }

  // Audio properties only update while the node is tracked
  PwObjectTracker { objects: [ root.sink ] }

  // Any change (the bar, the panel's slider or your keybinds) makes the panel pop out
  onVolumeChanged: Osd.notify("volume")
  onMutedChanged: Osd.notify("volume")

  function setVolume(v) {
    if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(1, v))
  }
  function changeVolume(delta) { setVolume(volume + delta) }
  function toggleMute() {
    if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
  }
}
