import QtQuick

// The album art and title fly between the bar and the music popup, while the equalizer expands into
// a full-width waveform. The movement follows the same idea as the clock on the lockscreen.
//
// The art and title are drawn at their FINAL size and shrunk with `scale` (changing the size every
// frame makes pictures reload and text jitter). The bar items fade out as these travelling copies
// take over, and the popup keeps empty places for them (artTarget, titleTarget, and waveTarget).
//
// This sits above the whole screen, outside of the popup: the popup cuts off whatever goes past
// its edges, and the music icon is in the bar, below it.
Item {
  id: root

  property bool active: false      // the music popup is open
  property Item panel              // the panel the popup is in, it moves while it opens

  property Item chipArt            // the thumbnail in the bar
  property Item chipTitle          // the text in the bar
  property Item chipWave           // the complete closed music chip
  property Item targetArt          // where the art goes in the popup
  property Item targetTitle        // where the title goes in the popup
  property Item targetWave         // where the expanded waveform goes in the popup

  // 0 = in the bar, 1 = in the popup
  property real m: 0
  visible: m > 0

  function lerp(a, b, t) { return a + (b - a) * t }

  // Where the art, title, and waveform start in the bar and end in the popup.
  property point artFrom: Qt.point(0, 0)
  property point artTo: Qt.point(0, 0)
  property point titleFrom: Qt.point(0, 0)
  property point titleTo: Qt.point(0, 0)
  property point waveFrom: Qt.point(0, 0)
  property point waveTo: Qt.point(0, 0)

  // The places are measured again on EVERY frame while this is on screen. The popup's content
  // moves inside the panel by itself (the progress bar appears once the song's length is known,
  // the panel grows or moves while it opens), and nothing tells us when, so waiting for a change
  // leaves the travelling items at places that are not there anymore.
  function measure() {
    if (chipArt) artFrom = mapFromItem(chipArt, chipArt.width / 2, chipArt.height / 2)
    if (targetArt) artTo = mapFromItem(targetArt, targetArt.width / 2, targetArt.height / 2)
    if (chipTitle) titleFrom = mapFromItem(chipTitle, 0, chipTitle.height / 2)
    if (targetTitle) titleTo = mapFromItem(targetTitle, 0, targetTitle.height / 2)
    if (chipWave) waveFrom = mapFromItem(chipWave, chipWave.width / 2, chipWave.height / 2)
    if (targetWave) waveTo = mapFromItem(targetWave, targetWave.width / 2, targetWave.height / 2)
  }

  FrameAnimation {
    running: root.active || root.m > 0
    onTriggered: root.measure()
  }

  // Fade the bar items out as their travelling copies take over.
  Binding { target: Media; property: "flight"; value: root.m }

  // The same times and curves as the panel (MorphPopout.qml), so the picture, title, and waveform
  // move with it as one. Leaving the bar: a strong start and a soft landing. Coming back: it gathers speed.
  NumberAnimation {
    id: openAnim
    target: root
    property: "m"
    to: 1
    duration: Theme.openTime
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.23, 1.0, 0.32, 1.0, 1.0, 1.0]
  }
  NumberAnimation {
    id: closeAnim
    target: root
    property: "m"
    to: 0
    duration: Theme.closeTime
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.755, 0.05, 0.855, 0.06, 1.0, 1.0]
  }

  onActiveChanged: {
    measure()
    if (active) {
      closeAnim.stop()
      openAnim.start()
    } else {
      openAnim.stop()
      closeAnim.start()
    }
  }

  // The closed music chip morphs into a full-width waveform in the popup.
  Item {
    id: wave

    readonly property int bars: 31
    readonly property real barWidth: 3
    readonly property real chipGap: root.chipWave
      ? Math.max(1, (root.chipWave.width - 24 - bars * barWidth) / (bars - 1))
      : 2
    readonly property real fullGap: root.targetWave
      ? Math.max(1, (root.targetWave.width - 24 - bars * barWidth) / (bars - 1))
      : 4
    readonly property real gap: root.lerp(chipGap, fullGap, root.m)
    readonly property real corner: root.lerp(8, height / 2, root.m)

    width: root.lerp(root.chipWave ? root.chipWave.width : 13,
                     root.targetWave ? root.targetWave.width : 300, root.m)
    height: root.lerp(root.chipWave ? root.chipWave.height : 14,
                      root.targetWave ? root.targetWave.height : 34, root.m)
    x: root.lerp(root.waveFrom.x, root.waveTo.x, root.m) - width / 2
    y: root.lerp(root.waveFrom.y, root.waveTo.y, root.m) - height / 2
    opacity: root.m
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
    width: root.targetArt ? root.targetArt.width : 300
    height: width
    transformOrigin: Item.Center
    scale: root.lerp(root.chipArt ? root.chipArt.width / width : 0.07, 1, root.m)

    x: root.lerp(root.artFrom.x, root.artTo.x, root.m) - width / 2
    y: root.lerp(root.artFrom.y, root.artTo.y, root.m) - height / 2

    // The corners are 6px in the bar and 20px in the popup, on screen. They are divided by the
    // scale because the whole thing is shrunk.
    readonly property real corner: root.lerp(6, 20, root.m) / scale

    // Without art: the same gray square and note as the popup
    Rectangle {
      anchors.fill: parent
      radius: art.corner
      color: Theme.surface
      visible: Media.artUrl === ""
    }
    Text {
      anchors.centerIn: parent
      visible: Media.artUrl === ""
      text: Icons.music
      color: Theme.accent
      font.pixelSize: 72
    }

    RoundedImage {
      anchors.fill: parent
      radius: art.corner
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
    width: root.targetTitle ? root.targetTitle.width : 300

    // It grows from its left edge, so it stays where the text starts
    transformOrigin: Item.Left
    scale: root.lerp(14 / 20, 1, root.m)
    opacity: root.m

    x: root.lerp(root.titleFrom.x, root.titleTo.x, root.m)
    y: root.lerp(root.titleFrom.y, root.titleTo.y, root.m) - height / 2
  }
}
