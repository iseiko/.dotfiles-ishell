import qs.services
import qs.components
import QtQuick

// The album art and title fly between the bar and the music page while the chip expands into a
// waveform. Everything rides the same spring as the panel. Only loaded while it is needed.
//
Item {
  id: root

  property bool active: false      // the music popup is open
  property var panel               // the PageHost
  property Item chipArt
  property Item chipTitle
  property Item chipWave
  property Item targetArt
  property Item targetTitle
  property Item targetWave

  signal landed()

  // 0 = in the bar, 1 = in the page
  property real m: 0
  readonly property real t: Motion.clamp01(m)

  function lerp(a, b, t) { return a + (b - a) * t }

  property point artFrom: Qt.point(0, 0)
  property point artTo: Qt.point(0, 0)
  property point titleFrom: Qt.point(0, 0)
  property point titleTo: Qt.point(0, 0)
  property point waveFrom: Qt.point(0, 0)
  property point waveTo: Qt.point(0, 0)
  property real fullWidth: 300

  // Targets are measured where the panel will come to rest, so the flight and the panel arrive
  // together. The last known targets stay valid while flying back.
  function measure() {
    if (chipArt) artFrom = mapFromItem(chipArt, chipArt.width / 2, chipArt.height / 2)
    if (chipTitle) titleFrom = mapFromItem(chipTitle, 0, chipTitle.height / 2)
    if (chipWave) waveFrom = mapFromItem(chipWave, chipWave.width / 2, chipWave.height / 2)
    if (!active || !targetArt || targetArt.width <= 0) return
    fullWidth = targetArt.width
    artTo = panel.restPoint(targetArt, targetArt.width / 2, targetArt.height / 2)
    titleTo = panel.restPoint(targetTitle, 0, targetTitle.height / 2)
    waveTo = panel.restPoint(targetWave, targetWave.width / 2, targetWave.height / 2)
  }

  function go() {
    measure()
    Motion.springTo(root, "m", active ? 1 : 0, 0.004)
    if (!active && m === 0) Qt.callLater(landed)
  }

  onActiveChanged: go()
  onMChanged: Media.flight = m
  Component.onCompleted: Qt.callLater(go)
  Component.onDestruction: { Motion.release(root); Media.flight = 0 }

  // Re-measure only while something moves, or when the layout of the page changes
  Connections {
    target: Motion
    function onFrameChanged() { root.measure() }
    function onSettled() {
      root.measure()
      if (!root.active) root.landed()
    }
  }
  Connections {
    target: root.panel
    function onTargetHChanged() { Qt.callLater(root.measure) }
    function onTargetXChanged() { Qt.callLater(root.measure) }
  }

  // The closed music chip morphs into a full-width waveform in the popup.
  Item {
    id: wave

    readonly property int bars: 31
    readonly property real barWidth: 3
    readonly property real chipGap: root.chipWave
      ? Math.max(1, (root.chipWave.width - 24 - bars * barWidth) / (bars - 1))
      : 2
    readonly property real fullGap: root.fullWidth > 0
      ? Math.max(1, (root.fullWidth - 24 - bars * barWidth) / (bars - 1))
      : 4
    readonly property real gap: root.lerp(chipGap, fullGap, root.m)
    readonly property real corner: root.lerp(8, height / 2, root.m)

    width: root.lerp(root.chipWave ? root.chipWave.width : 13,
                     root.fullWidth, root.m)
    height: root.lerp(root.chipWave ? root.chipWave.height : 14,
                      34, root.m)
    x: root.lerp(root.waveFrom.x, root.waveTo.x, root.m) - width / 2
    y: root.lerp(root.waveFrom.y, root.waveTo.y, root.m) - height / 2
    opacity: root.t
    clip: true

    Rectangle {
      anchors.fill: parent
      radius: wave.corner
      color: Theme.overlay
      opacity: 0.8
    }

    Repeater {
      model: wave.bars

      delegate: Rectangle {
        id: bar
        required property int index
        property real pulse: 0.35

        readonly property real envelope: 0.2 + 0.8 * Math.abs(Math.sin(index * 2.17))
        width: wave.barWidth
        height: Math.max(2, wave.height * 0.72 * envelope
                            * (Media.playing ? 0.35 + pulse * 0.65 : 0.16))
        x: wave.width / 2 + (index - (wave.bars - 1) / 2) * (width + wave.gap) - width / 2
        anchors.verticalCenter: parent.verticalCenter
        radius: width / 2
        color: Theme.accent

        SequentialAnimation on pulse {
          running: Media.playing && root.m > 0
          loops: Animation.Infinite
          NumberAnimation {
            to: 0.95
            duration: 230 + bar.index * 13
            easing.type: Easing.InOutSine
          }
          NumberAnimation {
            to: 0.2
            duration: 210 + bar.index * 11
            easing.type: Easing.InOutSine
          }
          onRunningChanged: if (!running) bar.pulse = 0.35
        }
      }
    }
  }

  // ---- The album art ---------------------------------------------------------------
  Item {
    id: art

    // The final size, shrunk to the size of the thumbnail at the start
    width: root.fullWidth
    height: width
    transformOrigin: Item.Center
    scale: root.lerp(root.chipArt ? root.chipArt.width / width : 0.07, 1, root.m)

    x: root.lerp(root.artFrom.x, root.artTo.x, root.m) - width / 2
    y: root.lerp(root.artFrom.y, root.artTo.y, root.m) - height / 2

    // Corners follow the chip in the bar and the panel inset in the popup, on screen.
    // They are divided by the scale because the whole thing is shrunk.
    readonly property real corner: root.lerp(Motion.innerRadius(Motion.controlRadius, 4), Motion.panelInner(20), root.m) / scale

    // Without art: the same gray square and note as the popup
    Rectangle {
      anchors.fill: parent
      radius: art.corner
      color: Theme.surface
      visible: Media.artUrl === ""
    }
    Glyph {
      anchors.centerIn: parent
      visible: Media.artUrl === ""
      name: Icons.music
      color: Theme.accent
      size: 64
    }

    RoundedImage {
      anchors.fill: parent
      radius: art.corner
      decodeSize: 600
      source: Media.artUrl
    }
  }

  // ---- The title ---------------------------------------------------------------------
  Text {
    id: title

    // The final look (20 bold), shrunk to the bar's text (14) at the start
    text: Media.title
    color: Theme.text
    font.pixelSize: 20
    font.bold: true
    elide: Text.ElideRight
    width: root.fullWidth

    // It grows from its left edge, so it stays where the text starts
    transformOrigin: Item.Left
    scale: root.lerp(14 / 20, 1, root.m)
    opacity: root.t

    x: root.lerp(root.titleFrom.x, root.titleTo.x, root.m)
    y: root.lerp(root.titleFrom.y, root.titleTo.y, root.m) - height / 2
  }
}
