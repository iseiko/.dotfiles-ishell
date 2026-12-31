import qs
import qs.components
pragma Singleton

import Quickshell
import Quickshell.Io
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
  property var cards: []
  property string cardProfileError: ""

  // A name a person can read
  function nameOf(node) {
    if (!node) return "No device"
    return node.description || node.nickname || node.name
  }

  // Makes a device the default one. Pipewire remembers it, so it is still the one next time.
  function setOutput(node) { Pipewire.preferredDefaultAudioSink = node }
  function setInput(node) { Pipewire.preferredDefaultAudioSource = node }

  function refreshCards() {
    if (!cardProc.running) cardProc.running = true
  }

  function parseCards(text) {
    try {
      const listed = JSON.parse(text)
      cards = listed.map(card => {
        const profiles = Object.keys(card.profiles || {}).map(name => {
          const profile = card.profiles[name]
          return {
            name: name,
            description: profile.description || name,
            available: profile.available !== "no",
            active: card.active_profile === name
          }
        }).filter(profile => profile.available)
        return {
          name: card.name,
          description: (card.properties || {})["device.description"] || card.name,
          activeProfile: card.active_profile || "",
          profiles
        }
      }).filter(card => card.profiles.length > 0)
      cardProfileError = ""
    } catch (error) {
      cardProfileError = "Could not read sound-card profiles: " + error.message
    }
  }

  Process {
    id: cardProc
    command: ["pactl", "-f", "json", "list", "cards"]
    stdout: StdioCollector { onStreamFinished: root.parseCards(text) }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) root.cardProfileError = "Could not read sound-card profiles. Check PipeWire/PulseAudio."
    }
  }

  Process {
    id: setCardProfileProc
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.cardProfileError = "Could not activate that profile. Check the sound server."
        return
      }
      root.cardProfileError = ""
      refreshCards()
    }
  }

  function setCardProfile(cardName, profileName) {
    if (setCardProfileProc.running) return
    cardProfileError = ""
    setCardProfileProc.command = ["pactl", "set-card-profile", cardName, profileName]
    setCardProfileProc.running = true
  }

  // Audio properties only update while the node is tracked
  PwObjectTracker { objects: [ root.sink ] }

  // Any change from outside the panel shows the indicator
  // The first values arrive right after a sink is tracked; those are not user changes
  property bool armed: false
  onSinkChanged: { armed = false; arm.restart() }
  onAvailableChanged: { armed = false; arm.restart() }
  Timer { id: arm; interval: 800; running: true; onTriggered: root.armed = true }

  onVolumeChanged: if (armed) Osd.notify("volume")
  onMutedChanged: if (armed) Osd.notify("volume")

  function setVolume(v) {
    if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(1, v))
  }
  function changeVolume(delta) {
    if (!available) { pendingDelta += delta; return }   // started on demand: apply once known
    const next = Math.max(0, Math.min(1, volume + delta))
    if (Math.abs(next - volume) < 0.001 && Osd.hud === "volume") Osd.bumped()
    setVolume(next)
    Osd.show("volume")
  }
  property real pendingDelta: 0
  Connections {
    target: root
    function onArmedChanged() {
      if (root.armed && root.available && root.pendingDelta !== 0) {
        const d = root.pendingDelta
        root.pendingDelta = 0
        root.changeVolume(d)
      }
    }
  }
  function toggleMute() {
    if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
  }
}
