import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import qs.services
import qs.components

// What the lock screen shows on one output. Created when the session locks, destroyed after.
Item {
  id: content
  required property var lock
  focus: true

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  // p: 0 = desktop chrome, 1 = lock screen
  property real p: 0
  // fold: 0 = three islands, 1 = side islands retracted into the frame
  property real fold: 0
  // scan: 0 = padlock at rest, 1 = island grown around the checking ring
  property real scan: 0

  readonly property real t: Motion.clamp01(p)
  readonly property real f: Motion.clamp01(fold)

  // Everything that is not the clock appears in the second half of the animation
  readonly property real late: Math.max(0, Math.min(1, (t - 0.42) / 0.58))
  readonly property real lockIsland: 128
  readonly property real scanT: Motion.clamp01(scan)
  readonly property real islandW: lerp(lockIsland, 150, scanT)
  readonly property real islandH: lerp(Theme.barHeight, 112, scanT)
  readonly property bool ringOpen: !lock.closing && (lock.checking || lock.matched || lock.missed)

  function syncScan() {
    // Read the lock flags here, so a missed signal cannot leave the notch grown.
    const open = !lock.closing && (lock.checking || lock.matched || lock.missed)
    const target = open ? 1 : 0
    if (Math.abs(scan - target) < 0.002 && Math.abs(Motion.velocity(content, "scan")) < 0.002) return
    Motion.springTo(content, "scan", target, 0.004)
  }

  property bool surfaceUp: false
  property bool giveUp: false
  property bool started: false

  function tryStart() {
    if (started || lock.closing || !surfaceUp) return
    if (wallpaper.status !== Image.Ready && !giveUp) return
    started = true
    Motion.springTo(content, "fold", 1, 0.004)
    Motion.springTo(content, "p", 1, 0.003)
  }

  Timer {
    running: true
    interval: 60
    onTriggered: { content.surfaceUp = true; content.tryStart() }
  }
  Timer {
    running: true
    interval: 400
    onTriggered: { content.giveUp = true; content.tryStart() }
  }
  Connections {
    target: wallpaper
    function onStatusChanged() { content.tryStart() }
  }
  Connections {
    target: lock
    function onClosingChanged() {
      if (lock.closing) {
        Motion.springTo(content, "p", 0, 0.003)
        Motion.springTo(content, "fold", 0, 0.003)
      } else if (content.started) {
        Motion.springTo(content, "p", 1, 0.003)
        Motion.springTo(content, "fold", 1, 0.003)
      }
    }
  }

  Component.onDestruction: Motion.release(content)

  function lerp(a, b, t) { return a + (b - a) * t }
  function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

  readonly property string timeStr: Qt.formatDateTime(clock.date, "HH:mm")
  readonly property string displayName: {
    const n = lock.userName || ""
    return n.length ? n.charAt(0).toUpperCase() + n.slice(1) : "User"
  }
  // Leave the grown checking island clear. Idle, the clock sits lower; typing lifts it.
  property real auth: 0
  readonly property real authT: Motion.clamp01(auth)
  readonly property bool authOpen: lock.buffer.length > 0 || lock.status !== "" || lock.checking || lock.missed
  // Grown checking island is 112px. Keep the clock below it, including while typing.
  readonly property real islandClear: 140
  readonly property real idleClockTop: Math.round(Math.max(islandClear + 52, content.height * 0.16))
  readonly property real clockTop: Math.round(Math.max(islandClear, idleClockTop - authT * 52))
  readonly property real powerReserve: 42 + 88

  function syncAuth() {
    const open = lock.buffer.length > 0 || lock.status !== "" || lock.checking || lock.missed
    const target = open ? 1 : 0
    if (Math.abs(auth - target) < 0.002 && Math.abs(Motion.velocity(content, "auth")) < 0.002) return
    Motion.springTo(content, "auth", target, 0.002)
  }

  TextMetrics {
    id: barTime
    text: content.timeStr
    font.pixelSize: 15
    font.bold: true
  }
  TextMetrics {
    id: barDate
    text: Qt.formatDateTime(clock.date, "ddd, dd MMM yyyy")
    font.pixelSize: 15
  }

  readonly property real barRowWidth: barTime.width + 12 + barDate.width
  readonly property real startTimeX: width / 2 - barRowWidth / 2 + barTime.width / 2
  readonly property real startDateX: width / 2 - barRowWidth / 2 + barTime.width + 12 + barDate.width / 2
  readonly property real startY: Theme.barHeight / 2

  readonly property real endY_time: stack.y + timeTarget.y + timeTarget.height / 2
  readonly property real endY_date: stack.y + dateTarget.y + dateTarget.height / 2

  Rectangle {
    anchors.fill: parent
    color: Theme.base
  }
  Image {
    id: wallpaper
    anchors.fill: parent
    source: lock.wallpaperPath
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    sourceSize: Qt.size(Math.max(1, content.width) * Screen.devicePixelRatio, Math.max(1, content.height) * Screen.devicePixelRatio)
  }
  RoundedImage {
    anchors.fill: parent
    radius: 0
    decodeSize: 256
    blurAmount: 0.25
    source: lock.wallpaperPath
    opacity: content.t
    visible: content.t > 0
  }
  Image {
    id: wallpaperProbe
    visible: false
    asynchronous: true
    source: lock.wallpaperPath
  }

  ChromeShape {
    anchors.fill: parent
    base: Theme.barHeight
    leftBase: content.lerp(Theme.barHeight, Theme.border, content.f)
    rightBase: content.lerp(Theme.barHeight, Theme.border, content.f)
    centerBase: content.lerp(Theme.barHeight, content.islandH, content.f)
    leftW: ghost.leftWidth
    centerW: content.lerp(ghost.centerWidth, content.islandW, content.f)
    rightW: ghost.rightWidth
  }

  Bar {
    id: ghost
    visible: content.f < 0.995 || lock.closing
    showClock: false
    sideFold: content.f
    enabled: false
    clip: true
    x: 0
    width: parent.width
    height: Theme.barHeight
    y: 0
  }

  // Padlock in the middle island. While the password is checked the island
  // grows and a ring of ticks turns around it: green and closed on a match,
  // red on a miss.
  Item {
    id: lockBadge
    anchors.horizontalCenter: parent.horizontalCenter
    y: content.lerp(Theme.barHeight, content.islandH, content.f) / 2 - height / 2
    width: 88
    height: 88
    opacity: Math.max(0, (content.f - 0.35) / 0.45)
    transform: Translate { x: (lock.missed || lock.status !== "") ? content.shake * 0.55 : 0 }

    readonly property color ink: lock.rejected || lock.missed || lock.status !== "" ? Theme.danger
                               : lock.matched || lock.closing ? Theme.success
                               : Theme.text

    Item {
      id: tickRing
      anchors.centerIn: parent
      width: diameter + 2 * tick
      height: width
      visible: shown > 0.01
      opacity: shown

      readonly property real diameter: 64
      readonly property real tick: 6.5
      readonly property int count: 48
      readonly property real tail: 0.42
      readonly property real shown: content.scanT
      readonly property bool scanning: lock.checking
      readonly property bool closed: lock.matched || lock.closing
      readonly property bool alert: lock.missed
      readonly property color hue: lockBadge.ink

      property real head: 0
      property real fill: 0

      NumberAnimation on head {
        from: 0
        to: 1
        duration: 420
        loops: Animation.Infinite
        running: tickRing.scanning && !tickRing.closed
      }

      NumberAnimation {
        id: closeRing
        target: tickRing
        property: "fill"
        from: 0
        to: 1
        duration: 220
        easing.type: Easing.OutCubic
      }

      onClosedChanged: {
        if (tickRing.closed) closeRing.restart()
        else {
          closeRing.stop()
          tickRing.fill = 0
        }
      }

      Repeater {
        model: tickRing.count

        Item {
          id: spoke
          required property int index

          readonly property real behind: (tickRing.head - spoke.index / tickRing.count + 1) % 1
          readonly property real glow: tickRing.alert ? 1
            : Math.max(0.18,
                tickRing.scanning ? 1 - spoke.behind / tickRing.tail : 0,
                spoke.behind <= tickRing.fill ? 1 : 0)

          anchors.fill: parent
          rotation: spoke.index * 360 / tickRing.count

          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: tickRing.tick * (1 - tickRing.shown)
            width: 2.3
            height: tickRing.tick * tickRing.shown
            radius: width / 2
            color: tickRing.hue
            opacity: spoke.glow
          }
        }
      }
    }

    Padlock {
      anchors.centerIn: parent
      size: 16 + 6 * content.scanT
      opened: lock.matched || lock.closing
      tint: lock.rejected || lock.missed || lock.status !== "" ? Theme.danger : Theme.text
    }
  }

  Connections {
    target: lock
    function onCheckingChanged() { content.syncScan() }
    function onMatchedChanged() { content.syncScan() }
    function onMissedChanged() { content.syncScan() }
    function onClosingChanged() { content.syncScan() }
    function onRejectedChanged() { content.syncScan() }
  }

  // Keep the notch and the password field in step with the lock, even if a signal was missed.
  Timer {
    interval: 100
    repeat: true
    running: true
    onTriggered: {
      content.syncScan()
      content.syncAuth()
    }
  }

  Rectangle {
    anchors.fill: parent
    opacity: content.t
    gradient: Gradient {
      GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.30) }
      GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, 0.18) }
      GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
    }
  }

  Keys.onPressed: event => {
    if (lock.closing || lock.checking || lock.matched) { event.accepted = true; return }

    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      lock.submit()
    } else if (event.key === Qt.Key_Backspace) {
      if (lock.status !== "" || lock.missed) lock.returnToStandby()
      else lock.buffer = lock.buffer.slice(0, -1)
      lock.clearReject()
    } else if (event.key === Qt.Key_Escape) {
      lock.buffer = ""
      lock.returnToStandby()
      lock.clearReject()
    } else if (event.text.length > 0 && !(event.modifiers & Qt.ControlModifier)) {
      // A new key during the failure hold starts the next attempt.
      if (lock.status !== "" || lock.missed) lock.returnToStandby()
      lock.clearReject()
      lock.buffer += event.text
    }
    event.accepted = true
  }

  Column {
    id: stack
    anchors.horizontalCenter: parent.horizontalCenter
    y: content.clockTop
    spacing: 0

    Text {
      id: dateTarget
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
      font.family: "Noto Sans"
      font.pixelSize: 24
      font.weight: Font.Medium
      opacity: 0
    }
    Text {
      id: timeTarget
      anchors.horizontalCenter: parent.horizontalCenter
      text: content.timeStr
      font.family: "Noto Sans"
      font.pixelSize: 156
      font.weight: Font.DemiBold
      opacity: 0
    }

    Item { width: 1; height: 18 }

    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: 118
      height: 118
      opacity: content.late
      scale: content.lerp(0.92, 1, content.late)

      Rectangle {
        anchors.fill: parent
        anchors.topMargin: 4
        radius: width / 2
        color: Qt.rgba(0, 0, 0, 0.32)
      }
      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "#2c2c2e"
        border.width: 1.5
        border.color: Qt.rgba(1, 1, 1, 0.28)

        RoundedImage {
          id: avatar
          anchors.fill: parent
          anchors.margins: 1.5
          radius: 57.5
          decodeSize: 256
          visible: lock.avatarPath !== ""
          source: lock.avatarPath
        }
        Text {
          anchors.centerIn: parent
          visible: lock.avatarPath === "" || avatar.status !== Image.Ready
          text: content.displayName.charAt(0)
          color: Theme.text
          font.family: "Noto Sans"
          font.pixelSize: 44
          font.weight: Font.DemiBold
        }
      }
    }

    Item { width: 1; height: 10 }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: content.displayName
      color: Theme.text
      font.family: "Noto Sans"
      font.pixelSize: 18
      font.weight: Font.DemiBold
      opacity: content.late
    }

    Item { width: 1; height: 16 }

    Item {
      id: passBox
      anchors.horizontalCenter: parent.horizontalCenter
      width: 312; height: 48
      layer.enabled: true
      layer.smooth: true

      opacity: content.late * content.authT
      scale: content.lerp(0.78, 1, content.authT)
      transform: [
        Translate { y: (1 - content.authT) * 16 },
        Translate { x: content.shake }
      ]

      readonly property point glassOrigin: {
        const shaken = content.shake
        const scaled = passBox.scale
        const placed = stack.y
        return passBox.mapToItem(content, 0, 0)
      }

      Rectangle {
        anchors.fill: parent
        radius: 24
        color: Qt.rgba(1, 1, 1, 0.16)
        visible: wallpaperProbe.status !== Image.Ready
      }
      ShaderEffect {
        anchors.fill: parent
        visible: wallpaperProbe.status === Image.Ready
        fragmentShader: "shaders/glass.frag.qsb"
        property var source: wallpaperProbe
        property vector2d size: Qt.vector2d(passBox.width, passBox.height)
        property vector2d screen: Qt.vector2d(Math.max(1, content.width), Math.max(1, content.height))
        property vector2d origin: Qt.vector2d(passBox.glassOrigin.x, passBox.glassOrigin.y)
        property vector2d texSize: Qt.vector2d(Math.max(1, wallpaperProbe.implicitWidth), Math.max(1, wallpaperProbe.implicitHeight))
        property real radius: 24
        property real blur: 7
      }
      Rectangle {
        anchors.fill: parent
        radius: 24
        color: Qt.rgba(0.04, 0.05, 0.07, 0.28)
      }
      Rectangle {
        anchors.fill: parent
        radius: 24
        gradient: Gradient {
          GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.22) }
          GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.04) }
          GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
        border.width: 1
        border.color: lock.status !== "" ? Theme.danger : Qt.rgba(1, 1, 1, 0.40)
        Behavior on border.color { ColorAnimation { duration: 160 } }
      }

      Text {
        id: hint
        anchors.centerIn: parent
        visible: lock.buffer.length === 0
        text: "Enter Password"
        color: Qt.rgba(1, 1, 1, 0.72)
        font.family: "Noto Sans"
        font.pixelSize: 16
      }

      Row {
        anchors.centerIn: parent
        spacing: 9
        visible: lock.buffer.length > 0

        Repeater {
          model: Math.min(lock.buffer.length, 20)
          delegate: Rectangle {
            width: 10; height: 10; radius: 5
            color: Theme.text
            scale: 0
            Component.onCompleted: scale = 1
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
          }
        }
      }
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: text !== ""
      text: lock.status
      color: Theme.danger
      font.family: "Noto Sans"
      font.pixelSize: 13
      opacity: content.late
      topPadding: 8
    }
  }

  property real shake: 0
  SequentialAnimation {
    id: shakeAnim
    ScriptAction { script: Motion.kick(content, "shake", -900) }
    PauseAnimation { duration: 110 }
    ScriptAction { script: Motion.kick(content, "shake", 1100) }
    PauseAnimation { duration: 110 }
    ScriptAction { script: Motion.kick(content, "shake", -700) }
  }
  Connections {
    target: lock
    function onStatusChanged() {
      if (lock.status !== "") shakeAnim.restart()
      content.syncAuth()
    }
    function onBufferChanged() { content.syncAuth() }
    function onCheckingChanged() { content.syncAuth() }
    function onMissedChanged() { content.syncAuth() }
    function onMatchedChanged() { content.syncAuth() }
  }

  // Flying clock
  Text {
    text: content.timeStr
    color: Theme.text
    font.family: "Noto Sans"
    font.weight: Font.DemiBold
    font.pixelSize: 156
    transformOrigin: Item.Center
    scale: content.lerp(15 / 156, 1, content.t)
    x: content.lerp(content.startTimeX, content.width / 2, content.t) - width / 2
    y: content.lerp(content.startY, content.endY_time, content.t) - height / 2
  }

  Text {
    text: barDate.text
    color: Theme.subtext
    font.family: "Noto Sans"
    font.pixelSize: 24
    transformOrigin: Item.Center
    scale: content.lerp(15 / 24, 1, content.t)
    opacity: 1 - Math.min(1, content.t * 3)
    x: content.lerp(content.startDateX, content.width / 2, content.t) - width / 2
    y: content.lerp(content.startY, content.endY_date, content.t) - height / 2
  }
  Text {
    text: dateTarget.text
    color: Qt.rgba(1, 1, 1, 0.78)
    font.family: "Noto Sans"
    font.weight: Font.Medium
    font.pixelSize: 24
    transformOrigin: Item.Center
    scale: content.lerp(15 / 24, 1, content.t)
    opacity: Math.max(0, Math.min(1, (content.t - 0.15) * 2))
    x: content.lerp(content.startDateX, content.width / 2, content.t) - width / 2
    y: content.lerp(content.startY, content.endY_date, content.t) - height / 2
  }

  // Apple-style Now Playing: glass pane, cover inset from the edges, title,
  // scrubber, and transport in the column beside it.
  Item {
    id: mediaCard
    visible: Media.player !== null
    anchors.horizontalCenter: parent.horizontalCenter
    // Sit just under the clock block. A y binding was landing at 0 and parking
    // the card on the date; anchors follow the stack after it has laid out.
    anchors.top: stack.bottom
    anchors.topMargin: 22 + Math.round(content.authT * 18)
    width: Math.min(448, parent.width - 80)
    height: 204
    readonly property real cardRadius: 34
    readonly property real artPad: 18
    readonly property real artRadius: Motion.innerRadius(cardRadius, artPad)

    opacity: content.late
    transform: Translate { y: (1 - content.late) * 16 }

    readonly property var player: Media.player
    readonly property real position: player ? player.position : 0
    readonly property real length: player ? player.length : 0
    readonly property real ratio: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0
    readonly property bool timed: !!(player && player.lengthSupported && length > 0)
    readonly property bool seekable: !!(timed && player.canSeek && player.positionSupported)
    readonly property string subtitle: {
      if (Media.artist !== "") return Media.artist
      if (player && player.trackAlbum) return player.trackAlbum
      return ""
    }
    property color coverTint: "#7f93a8"

    function fmt(seconds) {
      if (!isFinite(seconds) || seconds < 0) return "0:00"
      const s = Math.floor(seconds)
      return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    Timer {
      interval: 500
      repeat: true
      running: !!(mediaCard.visible && Media.playing && mediaCard.player
               && mediaCard.player.positionSupported && content.late > 0.5)
      onTriggered: mediaCard.player.positionChanged()
    }

    // Cover colour is the fallback fill. The glass itself is one small blur of
    // the wallpaper already on screen, so it does not add a second full-screen pass.
    Image {
      id: artProbe
      visible: false
      asynchronous: true
      source: Media.artUrl
      sourceSize: Qt.size(16, 16)
      onStatusChanged: if (status === Image.Ready) tintCanvas.requestPaint()
    }
    Canvas {
      id: tintCanvas
      visible: false
      width: 16
      height: 16
      onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        ctx.drawImage(artProbe, 0, 0, width, height)
        const data = ctx.getImageData(0, 0, width, height).data
        let r = 0, g = 0, b = 0, n = 0
        for (let i = 0; i < data.length; i += 4) {
          const rr = data[i], gg = data[i + 1], bb = data[i + 2]
          const mx = Math.max(rr, gg, bb), mn = Math.min(rr, gg, bb)
          if (mx < 24 || mn > 236) continue
          r += rr; g += gg; b += bb; n++
        }
        if (n > 0) mediaCard.coverTint = Qt.rgba(r / n / 255, g / n / 255, b / n / 255, 1)
      }
    }

    Rectangle {
      anchors.fill: parent
      radius: mediaCard.cardRadius
      color: mediaCard.coverTint
      opacity: wallpaperProbe.status === Image.Ready ? 0.55 : 0.92
    }

    ShaderEffect {
      id: glass
      anchors.fill: parent
      visible: wallpaperProbe.status === Image.Ready
      fragmentShader: "shaders/glass.frag.qsb"
      property var source: wallpaperProbe
      property vector2d size: Qt.vector2d(Math.max(1, mediaCard.width), Math.max(1, mediaCard.height))
      property vector2d screen: Qt.vector2d(Math.max(1, content.width), Math.max(1, content.height))
      property vector2d origin: Qt.vector2d(mediaCard.x, mediaCard.y)
      property vector2d texSize: Qt.vector2d(Math.max(1, wallpaperProbe.implicitWidth), Math.max(1, wallpaperProbe.implicitHeight))
      property real radius: mediaCard.cardRadius
      property real blur: 7
    }

    Rectangle {
      anchors.fill: parent
      radius: mediaCard.cardRadius
      color: mediaCard.coverTint
      opacity: 0.22
    }
    Rectangle {
      anchors.fill: parent
      radius: mediaCard.cardRadius
      color: Qt.rgba(0.04, 0.05, 0.07, 0.28)
    }
    Rectangle {
      anchors.fill: parent
      radius: mediaCard.cardRadius
      gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.22) }
        GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.04) }
        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
      }
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.40)
    }

    Item {
      id: art
      x: 18
      y: 18
      width: parent.height - 36
      height: width

      Rectangle {
        anchors.fill: parent
        radius: mediaCard.artRadius
        color: Qt.rgba(0, 0, 0, 0.16)

        RoundedImage {
          anchors.fill: parent
          radius: mediaCard.artRadius
          source: Media.artUrl
          visible: Media.artUrl !== ""
        }
        Glyph {
          anchors.centerIn: parent
          visible: Media.artUrl === ""
          name: Icons.music
          color: Qt.rgba(1, 1, 1, 0.7)
          size: 46
        }
      }
    }

    Item {
      id: pane
      anchors.left: art.right
      anchors.leftMargin: 16
      anchors.right: parent.right
      anchors.rightMargin: 20
      anchors.top: parent.top
      anchors.topMargin: 20
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 16

      Text {
        id: trackTitle
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        text: Media.title
        color: "#ffffff"
        font.family: "Noto Sans"
        font.pixelSize: 18
        font.weight: Font.DemiBold
        elide: Text.ElideRight
      }
      Text {
        id: trackArtist
        anchors.left: parent.left
        anchors.right: mediaCard.timed ? remainLabel.left : parent.right
        anchors.rightMargin: mediaCard.timed ? 10 : 0
        anchors.top: trackTitle.bottom
        anchors.topMargin: 2
        visible: text !== ""
        text: mediaCard.subtitle
        color: Qt.rgba(1, 1, 1, 0.72)
        font.family: "Noto Sans"
        font.pixelSize: 14
        elide: Text.ElideRight
      }
      Text {
        id: remainLabel
        anchors.right: parent.right
        anchors.verticalCenter: trackArtist.visible ? trackArtist.verticalCenter : trackTitle.verticalCenter
        visible: mediaCard.timed
        text: mediaCard.fmt(Math.max(0, mediaCard.length - (scrub.dragging ? scrub.dragRatio * mediaCard.length : mediaCard.position)))
        color: Qt.rgba(1, 1, 1, 0.72)
        font.family: "Noto Sans"
        font.pixelSize: 13
      }

      Item {
        id: scrub
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: trackArtist.visible ? trackArtist.bottom : trackTitle.bottom
        anchors.topMargin: 10
        height: 28
        visible: mediaCard.timed

        property bool dragging: false
        property real dragRatio: 0
        readonly property real shown: dragging ? dragRatio : mediaCard.ratio
        readonly property real head: scrub.dragging ? scrub.dragRatio * mediaCard.length : mediaCard.position

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          height: scrubMouse.containsMouse || scrub.dragging ? 6 : 4
          radius: height / 2
          color: Qt.rgba(1, 1, 1, 0.32)
          Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

          Rectangle {
            width: Math.max(parent.height, parent.width * scrub.shown)
            height: parent.height
            radius: parent.radius
            color: "#ffffff"
          }
        }

        Text {
          anchors.left: parent.left
          anchors.bottom: parent.bottom
          text: mediaCard.fmt(scrub.head)
          color: Qt.rgba(1, 1, 1, 0.7)
          font.family: "Noto Sans"
          font.pixelSize: 12
        }

        MouseArea {
          id: scrubMouse
          anchors.fill: parent
          hoverEnabled: true
          enabled: mediaCard.seekable
          cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
          function ratioAt(x) { return Math.max(0, Math.min(1, x / width)) }
          onPressed: mouse => { scrub.dragging = true; scrub.dragRatio = ratioAt(mouse.x) }
          onPositionChanged: mouse => { if (scrub.dragging) scrub.dragRatio = ratioAt(mouse.x) }
          onReleased: {
            if (mediaCard.player) mediaCard.player.position = scrub.dragRatio * mediaCard.length
            scrub.dragging = false
          }
          onCanceled: scrub.dragging = false
        }
      }

      Row {
        id: controls
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: 28

        Item {
          width: 44; height: 40
          opacity: Media.player && Media.player.canGoPrevious ? 1 : 0.35
          scale: prevMouse.pressed ? 0.86 : 1
          Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
          Glyph { anchors.centerIn: parent; name: Icons.prev; color: "#ffffff"; size: 26 }
          MouseArea {
            id: prevMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (Media.player && Media.player.canGoPrevious) Media.player.previous()
          }
        }
        Item {
          width: 44; height: 40
          scale: playMouse.pressed ? 0.86 : 1
          Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
          Glyph {
            anchors.centerIn: parent
            name: Media.playing ? Icons.pause : Icons.play
            color: "#ffffff"
            size: 28
          }
          MouseArea {
            id: playMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (Media.player && Media.player.canTogglePlaying) Media.player.togglePlaying()
          }
        }
        Item {
          width: 44; height: 40
          opacity: Media.player && Media.player.canGoNext ? 1 : 0.35
          scale: nextMouse.pressed ? 0.86 : 1
          Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
          Glyph { anchors.centerIn: parent; name: Icons.next; color: "#ffffff"; size: 26 }
          MouseArea {
            id: nextMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (Media.player && Media.player.canGoNext) Media.player.next()
          }
        }
      }
    }
  }

  Row {
    id: powerRow
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 42
    spacing: 18

    Repeater {
      model: [
        {
          label: "Logout", icon: Icons.logout, danger: false,
          cmd: ["sh", "-c", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"]
        },
        { label: "Suspend",   icon: Icons.suspend,   danger: false, cmd: ["systemctl", "suspend"] },
        { label: "Hibernate", icon: Icons.hibernate, danger: false, cmd: ["systemctl", "hibernate"] },
        { label: "Reboot",    icon: Icons.reboot,    danger: true,  cmd: ["systemctl", "reboot"] },
        { label: "Shutdown",  icon: Icons.power,     danger: true,  cmd: ["systemctl", "poweroff"] }
      ]

      delegate: Item {
        id: btn
        required property var modelData
        required property int index

        property bool armed: false
        property real remaining: 0

        readonly property real appear: Math.max(0, Math.min(1, (content.late - index * 0.12) / 0.64))

        width: 76
        height: 88
        opacity: appear
        transform: Translate { y: (1 - btn.appear) * 16 }
        // ShaderEffect ignores parent opacity unless the button is layered.
        layer.enabled: true
        layer.smooth: true

        function disarm() {
          armed = false
          countdown.stop()
          remaining = 0
        }

        Timer {
          id: disarmTimer
          interval: 3000
          onTriggered: btn.disarm()
        }
        NumberAnimation {
          id: countdown
          target: btn
          property: "remaining"
          from: 1
          to: 0
          duration: 3000
        }

        Column {
          id: btnCol
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: 9

          Item {
            id: disc
            anchors.horizontalCenter: parent.horizontalCenter
            width: 56; height: 56
            scale: btnMouse.pressed ? 0.92 : btn.armed ? 1.06 : 1
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            readonly property real glassX: powerRow.x + btn.x + btnCol.x + disc.x + (1 - disc.scale) * disc.width / 2
            readonly property real glassY: powerRow.y + btn.y + btnCol.y + disc.y + (1 - btn.appear) * 16 + (1 - disc.scale) * disc.height / 2

            Rectangle {
              anchors.fill: parent
              radius: 28
              color: Qt.rgba(1, 1, 1, 0.16)
              visible: wallpaperProbe.status !== Image.Ready && !btn.armed
            }
            ShaderEffect {
              anchors.fill: parent
              visible: wallpaperProbe.status === Image.Ready && !btn.armed
              fragmentShader: "shaders/glass.frag.qsb"
              property var source: wallpaperProbe
              property vector2d size: Qt.vector2d(disc.width, disc.height)
              property vector2d screen: Qt.vector2d(Math.max(1, content.width), Math.max(1, content.height))
              property vector2d origin: Qt.vector2d(disc.glassX, disc.glassY)
              property vector2d texSize: Qt.vector2d(Math.max(1, wallpaperProbe.implicitWidth), Math.max(1, wallpaperProbe.implicitHeight))
              property real radius: 28
              property real blur: 8
            }
            Rectangle {
              anchors.fill: parent
              radius: 28
              visible: !btn.armed
              color: btnMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0.04, 0.05, 0.07, 0.22)
              Behavior on color { ColorAnimation { duration: 150 } }
            }
            Rectangle {
              anchors.fill: parent
              radius: 28
              visible: !btn.armed
              gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.28) }
                GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.05) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
              }
              border.width: 1
              border.color: Qt.rgba(1, 1, 1, 0.48)
            }
            Rectangle {
              anchors.fill: parent
              radius: 28
              visible: btn.armed
              color: Theme.danger
            }

            Glyph {
              anchors.centerIn: parent
              name: btn.modelData.icon
              color: btn.armed ? Theme.text : btn.modelData.danger ? Theme.danger : Theme.text
              size: 20
            }

            MouseArea {
              id: btnMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (btn.armed) {
                  btn.disarm()
                  disarmTimer.stop()
                  Quickshell.execDetached(btn.modelData.cmd)
                } else {
                  btn.armed = true
                  disarmTimer.restart()
                  countdown.restart()
                }
              }
            }
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.armed ? "Click again" : btn.modelData.label
            color: btn.armed ? Theme.danger : Qt.rgba(1, 1, 1, 0.72)
            font.family: "Noto Sans"
            font.pixelSize: 11
            font.weight: btn.armed ? Font.DemiBold : Font.Medium
          }
        }

        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: parent.bottom
          width: 46 * btn.remaining
          height: 2
          radius: 1
          color: Theme.danger
          visible: btn.armed
        }
      }
    }
  }
}
