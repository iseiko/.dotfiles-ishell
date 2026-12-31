import QtQuick
import qs.services
import qs.components

// Compact level indicator under the right island: a thick pill with the icon inside, in a bump
// that ChromeShape draws from osdX / osdW / osdH. It takes no input.
Item {
  id: root

  property real sceneWidth: 0
  property real islandWidth: 300

  readonly property real pillH: 30
  readonly property real padX: 12
  readonly property real padBottom: 8
  readonly property real fullH: pillH + padBottom
  readonly property real pillW: Math.max(120, Math.min(210, islandWidth - 2 * (padX + 50)))

  property string kind: "volume"     // kept while closing
  property real grow: 0              // 0..1
  property real level: 0
  property real stretch: 0
  property real swap: 1

  readonly property bool shown: Osd.hud !== ""
  readonly property real osdH: Math.max(0, grow) * fullH
  readonly property real osdW: (pillW + padX * 2) * (0.8 + 0.2 * Motion.clamp01(grow)) + stretch
  readonly property real osdX: sceneWidth - Motion.border - islandWidth / 2 - osdW / 2

  readonly property bool off: kind === "volume" ? (Audio.muted || Audio.volume <= 0)
                            : kind === "kbdlight" ? KbdLight.level <= 0
                            : kind === "night" ? !Night.active : false
  readonly property real target: kind === "volume" ? (Audio.muted ? 0 : Audio.volume)
                               : kind === "kbdlight" ? KbdLight.level
                               : kind === "night" ? Night.warmth
                               : Brightness.value
  readonly property string glyph: kind === "volume" ? Icons.volume(Audio.volume, Audio.muted)
                                : kind === "kbdlight" ? (off ? Icons.kbdLightOff : Icons.kbdLight)
                                : kind === "night" ? Icons.named("moon")
                                : Icons.brightness(Brightness.value)
  // Keyboards with a handful of levels get one segment per level
  readonly property int steps: kind === "kbdlight" && KbdLight.maximum > 1 && KbdLight.maximum <= 5
                               ? KbdLight.maximum : 0

  Connections {
    target: Osd
    function onHudChanged() {
      if (Osd.hud === "") {
        Motion.springTo(root, "grow", 0, 0.01)
        return
      }
      const changed = root.kind !== Osd.hud
      root.kind = Osd.hud
      if (root.grow <= 0.01) {
        Motion.snap(root, "level", root.target)
        Motion.snap(root, "swap", 1)
      } else if (changed) {
        Motion.snap(root, "swap", 0)
        Motion.springTo(root, "swap", 1, 0.01)
      }
      Motion.springTo(root, "grow", 1, 0.005)
    }
    function onBumped() { Motion.kick(root, "stretch", 260) }
  }

  onTargetChanged: Motion.springTo(root, "level", target, 0.003)
  onGrowChanged: if (!shown && grow <= 0) Motion.snap(root, "grow", 0)

  x: osdX
  y: Motion.barHeight
  width: osdW
  height: osdH
  visible: osdH > 0.5
  clip: true

  Item {
    id: pill
    x: (root.width - width) / 2
    y: root.height - root.fullH
    width: root.pillW + root.stretch
    height: root.pillH
    opacity: Motion.clamp01((root.grow - 0.3) / 0.6)

    readonly property real fill: Motion.clamp01(root.level)

    ShaderEffect {
      anchors.fill: parent
      fragmentShader: "shaders/pill.frag.qsb"
      property vector2d size: Qt.vector2d(pill.width, pill.height)
      property real fill: pill.fill
      property color track: "#3a3a3c"
      property color ink: "#f5f5f7"
    }

    // Gaps between segments
    Repeater {
      model: Math.max(0, root.steps - 1)
      Rectangle {
        required property int index
        x: pill.width * (index + 1) / root.steps - 1
        width: 2
        height: pill.height
        color: Qt.rgba(0, 0, 0, 0.35)
      }
    }

    Glyph {
      x: 8
      anchors.verticalCenter: parent.verticalCenter
      name: root.glyph
      size: 17
      color: root.off ? Theme.danger : "#f5f5f7"
      opacity: Motion.clamp01(root.swap)
      scale: 0.7 + 0.3 * root.swap
    }

    // Dark copy over the filled part
    Item {
      width: pill.width * pill.fill
      height: pill.height
      clip: true
      Glyph {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        name: root.glyph
        size: 17
        color: "#6e6e73"
        opacity: Motion.clamp01(root.swap)
        scale: 0.7 + 0.3 * root.swap
      }
    }
  }
}
