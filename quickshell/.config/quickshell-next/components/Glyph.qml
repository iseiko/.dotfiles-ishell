import QtQuick

// SF Symbols–style icon: filled, rounded, drawn on a 24 pt grid so it stays sharp at bar size.
Item {
  id: root

  property string name: ""
  property color color: "#ffffff"
  property real size: 16

  width: size
  height: size

  readonly property string kind: {
    const n = name || ""
    return n.indexOf(":") >= 0 ? n.split(":")[0] : n
  }
  readonly property real batteryLevel: {
    const n = name || ""
    if (n.indexOf("battery") !== 0) return 1
    const parts = n.split(":")
    if (parts.length < 2) return 1
    const v = Number(parts[1])
    return isFinite(v) ? Math.max(0, Math.min(1, v / 100)) : 1
  }
  readonly property bool batteryCharge: (name || "").indexOf(":charge") >= 0

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Cooperative

    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.clearRect(0, 0, width, height)
      if (root.name === "" || width < 1 || height < 1) return

      const s = Math.min(width, height) / 24
      ctx.save()
      ctx.translate((width - 24 * s) / 2, (height - 24 * s) / 2)
      ctx.scale(s, s)
      ctx.lineCap = "round"
      ctx.lineJoin = "round"
      ctx.fillStyle = root.color
      ctx.strokeStyle = root.color
      draw(ctx, root.kind)
      ctx.restore()
    }

    function rr(ctx, x, y, w, h, r) {
      const rad = Math.max(0, Math.min(r, w / 2, h / 2))
      ctx.beginPath()
      ctx.moveTo(x + rad, y)
      ctx.arcTo(x + w, y, x + w, y + h, rad)
      ctx.arcTo(x + w, y + h, x, y + h, rad)
      ctx.arcTo(x, y + h, x, y, rad)
      ctx.arcTo(x, y, x + w, y, rad)
      ctx.closePath()
    }

    function slash(ctx) {
      ctx.save()
      ctx.strokeStyle = root.color
      ctx.lineWidth = 2.1
      ctx.beginPath()
      ctx.moveTo(4.2, 4.2)
      ctx.lineTo(19.8, 19.8)
      ctx.stroke()
      ctx.restore()
    }

    function draw(ctx, kind) {
      switch (kind) {
      case "apps":
        canvas.rr(ctx, 3.2, 3.2, 7.4, 7.4, 2.1); ctx.fill()
        canvas.rr(ctx, 13.4, 3.2, 7.4, 7.4, 2.1); ctx.fill()
        canvas.rr(ctx, 3.2, 13.4, 7.4, 7.4, 2.1); ctx.fill()
        canvas.rr(ctx, 13.4, 13.4, 7.4, 7.4, 2.1); ctx.fill()
        break

      case "power":
        ctx.lineWidth = 2.05
        ctx.beginPath()
        ctx.arc(12, 13.15, 6.55, -Math.PI * 0.68, Math.PI * 1.68, false)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(12, 3.15)
        ctx.lineTo(12, 11.6)
        ctx.stroke()
        break

      case "logout":
        ctx.lineWidth = 1.95
        canvas.rr(ctx, 3.2, 3.8, 9.6, 16.4, 2.4); ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(9.4, 12)
        ctx.lineTo(20.6, 12)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(16.8, 8.15)
        ctx.lineTo(20.8, 12)
        ctx.lineTo(16.8, 15.85)
        ctx.stroke()
        break

      case "lock":
        ctx.lineWidth = 2
        ctx.beginPath()
        ctx.arc(12, 10.1, 3.7, Math.PI, 0, false)
        ctx.stroke()
        canvas.rr(ctx, 5.4, 10.2, 13.2, 9.4, 2.3); ctx.fill()
        ctx.save()
        ctx.globalCompositeOperation = "destination-out"
        ctx.beginPath()
        ctx.arc(12, 14.2, 1.25, 0, Math.PI * 2)
        ctx.fill()
        ctx.restore()
        break

      case "lock-open":
        ctx.lineWidth = 2
        ctx.beginPath()
        ctx.arc(14.6, 9.6, 3.7, Math.PI * 1.05, Math.PI * 1.95, false)
        ctx.stroke()
        canvas.rr(ctx, 5.4, 10.2, 13.2, 9.4, 2.3); ctx.fill()
        ctx.save()
        ctx.globalCompositeOperation = "destination-out"
        ctx.beginPath()
        ctx.arc(12, 14.2, 1.25, 0, Math.PI * 2)
        ctx.fill()
        ctx.restore()
        break

      case "suspend":
      case "moon":
        ctx.beginPath()
        ctx.arc(11.1, 12.2, 7.5, 0, Math.PI * 2)
        ctx.fill()
        ctx.save()
        ctx.globalCompositeOperation = "destination-out"
        ctx.beginPath()
        ctx.arc(15.4, 9.5, 6.5, 0, Math.PI * 2)
        ctx.fill()
        ctx.restore()
        break

      case "hibernate":
        ctx.lineWidth = 1.7
        for (let i = 0; i < 6; i++) {
          const a = -Math.PI / 2 + i * Math.PI / 3
          ctx.beginPath()
          ctx.moveTo(12, 12)
          ctx.lineTo(12 + Math.cos(a) * 8.4, 12 + Math.sin(a) * 8.4)
          ctx.stroke()
          const bx = 12 + Math.cos(a) * 5.15
          const by = 12 + Math.sin(a) * 5.15
          ctx.beginPath()
          ctx.moveTo(bx, by)
          ctx.lineTo(bx + Math.cos(a + 0.72) * 2.35, by + Math.sin(a + 0.72) * 2.35)
          ctx.moveTo(bx, by)
          ctx.lineTo(bx + Math.cos(a - 0.72) * 2.35, by + Math.sin(a - 0.72) * 2.35)
          ctx.stroke()
        }
        break

      case "reboot":
        ctx.lineWidth = 2
        ctx.beginPath()
        ctx.arc(12, 12.4, 6.7, -Math.PI * 0.05, Math.PI * 1.42, false)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(17.55, 4.15)
        ctx.lineTo(20.15, 8.55)
        ctx.lineTo(14.85, 8.35)
        ctx.closePath()
        ctx.fill()
        break

      case "play":
        // play.fill, optically centred, with soft corners
        ctx.beginPath()
        ctx.moveTo(8.7, 5.35)
        ctx.quadraticCurveTo(6.85, 4.95, 6.85, 6.7)
        ctx.lineTo(6.85, 17.3)
        ctx.quadraticCurveTo(6.85, 19.05, 8.7, 18.65)
        ctx.lineTo(18.15, 13.35)
        ctx.quadraticCurveTo(19.7, 12.05, 18.15, 10.7)
        ctx.closePath()
        ctx.fill()
        break

      case "pause":
        canvas.rr(ctx, 6.35, 4.55, 3.85, 14.9, 1.92); ctx.fill()
        canvas.rr(ctx, 13.8, 4.55, 3.85, 14.9, 1.92); ctx.fill()
        break

      case "prev":
        canvas.rr(ctx, 4.15, 5.45, 2.7, 13.1, 1.35); ctx.fill()
        ctx.beginPath()
        ctx.moveTo(18.85, 6.05)
        ctx.quadraticCurveTo(20.15, 5.45, 19.55, 7.05)
        ctx.lineTo(10.55, 11.15)
        ctx.quadraticCurveTo(9.05, 12, 10.55, 12.85)
        ctx.lineTo(19.55, 16.95)
        ctx.quadraticCurveTo(20.15, 18.55, 18.85, 17.95)
        ctx.closePath()
        ctx.fill()
        break

      case "next":
        canvas.rr(ctx, 17.15, 5.45, 2.7, 13.1, 1.35); ctx.fill()
        ctx.beginPath()
        ctx.moveTo(5.15, 6.05)
        ctx.quadraticCurveTo(3.85, 5.45, 4.45, 7.05)
        ctx.lineTo(13.45, 11.15)
        ctx.quadraticCurveTo(14.95, 12, 13.45, 12.85)
        ctx.lineTo(4.45, 16.95)
        ctx.quadraticCurveTo(3.85, 18.55, 5.15, 17.95)
        ctx.closePath()
        ctx.fill()
        break

      case "shuffle":
        ctx.lineWidth = 1.85
        ctx.beginPath()
        ctx.moveTo(3.4, 7.1)
        ctx.lineTo(7.6, 7.1)
        ctx.bezierCurveTo(10.4, 7.1, 11.6, 9.2, 13.2, 12)
        ctx.bezierCurveTo(14.8, 14.8, 16.1, 16.9, 18.4, 16.9)
        ctx.lineTo(20.2, 16.9)
        ctx.moveTo(17.5, 14.5)
        ctx.lineTo(20.6, 16.9)
        ctx.lineTo(17.5, 19.3)
        ctx.moveTo(3.4, 16.9)
        ctx.lineTo(7.6, 16.9)
        ctx.bezierCurveTo(9.6, 16.9, 10.7, 15.6, 11.7, 14.1)
        ctx.moveTo(13.5, 10.2)
        ctx.bezierCurveTo(14.6, 8.4, 16.0, 7.1, 18.4, 7.1)
        ctx.lineTo(20.2, 7.1)
        ctx.moveTo(17.5, 4.7)
        ctx.lineTo(20.6, 7.1)
        ctx.lineTo(17.5, 9.5)
        ctx.stroke()
        break

      case "repeat":
      case "repeat-one":
        ctx.lineWidth = 1.85
        ctx.beginPath()
        ctx.moveTo(7.2, 7.3)
        ctx.lineTo(16.4, 7.3)
        ctx.quadraticCurveTo(19.4, 7.3, 19.4, 10.2)
        ctx.lineTo(19.4, 12.1)
        ctx.moveTo(17.2, 10.2)
        ctx.lineTo(19.4, 12.6)
        ctx.lineTo(21.6, 10.2)
        ctx.moveTo(16.8, 16.7)
        ctx.lineTo(7.6, 16.7)
        ctx.quadraticCurveTo(4.6, 16.7, 4.6, 13.8)
        ctx.lineTo(4.6, 11.9)
        ctx.moveTo(6.8, 13.8)
        ctx.lineTo(4.6, 11.4)
        ctx.lineTo(2.4, 13.8)
        ctx.stroke()
        if (kind === "repeat-one") {
          ctx.lineWidth = 1.6
          ctx.beginPath()
          ctx.moveTo(11.15, 10.3)
          ctx.lineTo(12.35, 9.5)
          ctx.lineTo(12.35, 14.6)
          ctx.stroke()
        }
        break

      case "music":
        ctx.beginPath()
        ctx.ellipse(9.15, 16.85, 3.55, 2.7, -0.42, 0, Math.PI * 2)
        ctx.fill()
        canvas.rr(ctx, 11.55, 4.15, 1.85, 13.3, 0.8); ctx.fill()
        ctx.beginPath()
        ctx.moveTo(13.2, 4.2)
        ctx.quadraticCurveTo(18.6, 5.1, 18.9, 8.6)
        ctx.quadraticCurveTo(18.7, 10.4, 16.4, 10.7)
        ctx.quadraticCurveTo(18.3, 8.3, 13.2, 7.15)
        ctx.closePath()
        ctx.fill()
        break

      case "bluetooth":
      case "bluetooth-connected":
      case "bluetooth-off":
        ctx.lineWidth = 2
        ctx.beginPath()
        ctx.moveTo(8.2, 7.4)
        ctx.lineTo(16.4, 16.2)
        ctx.lineTo(12, 20.1)
        ctx.lineTo(12, 3.9)
        ctx.lineTo(16.4, 7.8)
        ctx.lineTo(8.2, 16.6)
        ctx.stroke()
        if (kind === "bluetooth-off") canvas.slash(ctx)
        if (kind === "bluetooth-connected") {
          ctx.beginPath()
          ctx.arc(19.2, 12, 1.35, 0, Math.PI * 2)
          ctx.fill()
        }
        break

      case "wifi":
      case "wifi-1":
      case "wifi-2":
      case "wifi-3":
      case "wifi-off":
      case "wifi-none":
        drawWifi(ctx, kind)
        break

      case "ethernet":
        canvas.rr(ctx, 4.2, 8.4, 15.6, 9.4, 2)
        ctx.lineWidth = 2
        ctx.stroke()
        ctx.lineWidth = 1.7
        for (let i = 0; i < 4; i++) {
          ctx.beginPath()
          ctx.moveTo(7.2 + i * 3.1, 8.4)
          ctx.lineTo(7.2 + i * 3.1, 12.1)
          ctx.stroke()
        }
        canvas.rr(ctx, 8.4, 17.8, 7.2, 2.4, 0.8); ctx.fill()
        break

      case "keyboard":
      case "kbd-light":
      case "kbd-light-off":
        canvas.rr(ctx, 2.8, 7.2, 18.4, 11.4, 2.3)
        ctx.lineWidth = 1.9
        ctx.stroke()
        for (let r = 0; r < 2; r++) {
          for (let c = 0; c < 5; c++) {
            canvas.rr(ctx, 4.6 + c * 3.15, 9.2 + r * 3.15, 2.2, 2.1, 0.55)
            ctx.fill()
          }
        }
        canvas.rr(ctx, 7.4, 15.5, 9.2, 1.8, 0.6); ctx.fill()
        if (kind === "kbd-light") {
          ctx.lineWidth = 1.6
          ctx.beginPath(); ctx.moveTo(12, 5.4); ctx.lineTo(12, 3.2); ctx.stroke()
          ctx.beginPath(); ctx.moveTo(7.2, 5.8); ctx.lineTo(6.1, 3.8); ctx.stroke()
          ctx.beginPath(); ctx.moveTo(16.8, 5.8); ctx.lineTo(17.9, 3.8); ctx.stroke()
        }
        if (kind === "kbd-light-off") canvas.slash(ctx)
        break

      case "chevron-right":
        ctx.lineWidth = 2.15
        ctx.beginPath()
        ctx.moveTo(9.2, 5.6)
        ctx.lineTo(15.6, 12)
        ctx.lineTo(9.2, 18.4)
        ctx.stroke()
        break

      case "chevron-left":
        ctx.lineWidth = 2.15
        ctx.beginPath()
        ctx.moveTo(14.8, 5.6)
        ctx.lineTo(8.4, 12)
        ctx.lineTo(14.8, 18.4)
        ctx.stroke()
        break

      case "arrow-left":
        ctx.lineWidth = 2.1
        ctx.beginPath()
        ctx.moveTo(19.2, 12)
        ctx.lineTo(5.4, 12)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(10.4, 6.6)
        ctx.lineTo(5.2, 12)
        ctx.lineTo(10.4, 17.4)
        ctx.stroke()
        break

      case "clipboard":
        canvas.rr(ctx, 6.1, 5.4, 11.8, 15.2, 2.2)
        ctx.lineWidth = 1.9
        ctx.stroke()
        canvas.rr(ctx, 8.6, 3.2, 6.8, 3.6, 1.3); ctx.fill()
        ctx.lineWidth = 1.7
        ctx.beginPath(); ctx.moveTo(9, 11.2); ctx.lineTo(15, 11.2); ctx.stroke()
        ctx.beginPath(); ctx.moveTo(9, 14.4); ctx.lineTo(15, 14.4); ctx.stroke()
        ctx.beginPath(); ctx.moveTo(9, 17.4); ctx.lineTo(13.2, 17.4); ctx.stroke()
        break

      case "calendar":
        canvas.rr(ctx, 3.6, 5.4, 16.8, 15.2, 2.6)
        ctx.lineWidth = 1.9
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(3.6, 9.6)
        ctx.lineTo(20.4, 9.6)
        ctx.stroke()
        canvas.rr(ctx, 7.3, 3.2, 1.8, 4.2, 0.8); ctx.fill()
        canvas.rr(ctx, 14.9, 3.2, 1.8, 4.2, 0.8); ctx.fill()
        canvas.rr(ctx, 6.6, 12.2, 2.3, 2.3, 0.6); ctx.fill()
        canvas.rr(ctx, 10.85, 12.2, 2.3, 2.3, 0.6); ctx.fill()
        canvas.rr(ctx, 15.1, 12.2, 2.3, 2.3, 0.6); ctx.fill()
        break

      case "wallpaper":
        canvas.rr(ctx, 3.4, 5.2, 17.2, 13.6, 2.5)
        ctx.lineWidth = 1.9
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(8.3, 9.5, 1.45, 0, Math.PI * 2)
        ctx.fill()
        ctx.beginPath()
        ctx.moveTo(4.6, 16.6)
        ctx.lineTo(9.4, 12.1)
        ctx.lineTo(12.4, 14.8)
        ctx.lineTo(15.3, 11.4)
        ctx.lineTo(19.6, 16.6)
        ctx.closePath()
        ctx.fill()
        break

      case "settings":
        drawGear(ctx)
        break

      case "install":
        ctx.lineWidth = 2
        ctx.beginPath()
        ctx.moveTo(12, 4.2)
        ctx.lineTo(12, 14.4)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(8.1, 11.1)
        ctx.lineTo(12, 15.2)
        ctx.lineTo(15.9, 11.1)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(5.2, 17.6)
        ctx.lineTo(5.2, 19.4)
        ctx.quadraticCurveTo(5.2, 20.6, 6.5, 20.6)
        ctx.lineTo(17.5, 20.6)
        ctx.quadraticCurveTo(18.8, 20.6, 18.8, 19.4)
        ctx.lineTo(18.8, 17.6)
        ctx.stroke()
        break

      case "update":
        ctx.lineWidth = 2
        ctx.beginPath()
        ctx.arc(12, 12, 6.7, Math.PI * 0.15, Math.PI * 1.45, false)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(16.4, 4.4)
        ctx.lineTo(19.4, 8.5)
        ctx.lineTo(14.5, 8.6)
        ctx.closePath()
        ctx.fill()
        ctx.beginPath()
        ctx.arc(12, 12, 6.7, Math.PI * 1.15, Math.PI * 0.45, false)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(7.6, 19.6)
        ctx.lineTo(4.6, 15.5)
        ctx.lineTo(9.5, 15.4)
        ctx.closePath()
        ctx.fill()
        break

      case "volume":
      case "volume-mid":
      case "volume-low":
      case "volume-mute":
        drawVolume(ctx, kind)
        break

      case "brightness":
      case "brightness-mid":
      case "brightness-low":
        drawSun(ctx, kind)
        break

      case "bell":
        ctx.beginPath()
        ctx.moveTo(6.1, 15.6)
        ctx.quadraticCurveTo(6.1, 8.1, 12, 7.1)
        ctx.quadraticCurveTo(17.9, 8.1, 17.9, 15.6)
        ctx.lineTo(19.3, 17.2)
        ctx.lineTo(4.7, 17.2)
        ctx.closePath()
        ctx.fill()
        canvas.rr(ctx, 10.5, 4.3, 3, 2.6, 1.2); ctx.fill()
        ctx.beginPath()
        ctx.arc(12, 19.1, 1.7, 0.15, Math.PI - 0.15, false)
        ctx.fill()
        break

      case "battery":
        drawBattery(ctx)
        break

      case "faceid":
        drawFaceId(ctx)
        break

      case "checkmark":
        ctx.lineWidth = 2.4
        ctx.beginPath()
        ctx.moveTo(5.2, 12.4)
        ctx.lineTo(10.1, 17.2)
        ctx.lineTo(19.1, 6.8)
        ctx.stroke()
        break

      case "memory":
        canvas.rr(ctx, 3.6, 7.4, 16.8, 9.2, 1.8)
        ctx.lineWidth = 1.8
        ctx.stroke()
        for (let i = 0; i < 4; i++) {
          canvas.rr(ctx, 5.4 + i * 3.6, 9.4, 2.4, 5.2, 0.5); ctx.fill()
        }
        break

      case "storage":
        canvas.rr(ctx, 4.2, 5.2, 15.6, 13.6, 2.4)
        ctx.lineWidth = 1.9
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(12, 12.2, 3.3, 0, Math.PI * 2)
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(16.6, 8.1, 1, 0, Math.PI * 2)
        ctx.fill()
        break

      case "cpu":
        canvas.rr(ctx, 6.4, 6.4, 11.2, 11.2, 1.8); ctx.fill()
        ctx.lineWidth = 1.7
        for (let i = 0; i < 3; i++) {
          const p = 8.2 + i * 3.8
          ctx.beginPath(); ctx.moveTo(p, 3.4); ctx.lineTo(p, 6.4); ctx.stroke()
          ctx.beginPath(); ctx.moveTo(p, 17.6); ctx.lineTo(p, 20.6); ctx.stroke()
          ctx.beginPath(); ctx.moveTo(3.4, p); ctx.lineTo(6.4, p); ctx.stroke()
          ctx.beginPath(); ctx.moveTo(17.6, p); ctx.lineTo(20.6, p); ctx.stroke()
        }
        break

      case "gpu":
        canvas.rr(ctx, 3.4, 7.1, 17.2, 10.2, 2)
        ctx.lineWidth = 1.9
        ctx.stroke()
        ctx.beginPath(); ctx.arc(9.1, 12.2, 2.3, 0, Math.PI * 2); ctx.stroke()
        ctx.beginPath(); ctx.arc(15.2, 12.2, 2.3, 0, Math.PI * 2); ctx.stroke()
        canvas.rr(ctx, 6.2, 17.3, 3.2, 2.1, 0.6); ctx.fill()
        canvas.rr(ctx, 14.6, 17.3, 3.2, 2.1, 0.6); ctx.fill()
        break

      default:
        ctx.beginPath()
        ctx.arc(12, 12, 2.2, 0, Math.PI * 2)
        ctx.fill()
      }
    }

    function drawWifi(ctx, kind) {
      const level = kind === "wifi-1" ? 1 : kind === "wifi-2" ? 2 : kind === "wifi-3" || kind === "wifi" ? 3 : 0
      ctx.lineWidth = 2.25
      const arcs = [
        { r: 8.6, a0: Math.PI * 1.18, a1: Math.PI * 1.82 },
        { r: 5.9, a0: Math.PI * 1.16, a1: Math.PI * 1.84 },
        { r: 3.15, a0: Math.PI * 1.14, a1: Math.PI * 1.86 }
      ]
      for (let i = 0; i < 3; i++) {
        ctx.globalAlpha = (kind === "wifi-none" || kind === "wifi-off" || i >= 3 - level) ? 1 : 0.28
        if (kind === "wifi-none") ctx.globalAlpha = 0.9
        ctx.beginPath()
        ctx.arc(12, 16.6, arcs[i].r, arcs[i].a0, arcs[i].a1, false)
        ctx.stroke()
      }
      ctx.globalAlpha = 1
      ctx.beginPath()
      ctx.arc(12, 17.5, 1.35, 0, Math.PI * 2)
      ctx.fill()
      if (kind === "wifi-off") canvas.slash(ctx)
    }

    function drawVolume(ctx, kind) {
      ctx.beginPath()
      ctx.moveTo(4.2, 9.3)
      ctx.lineTo(7.6, 9.3)
      ctx.lineTo(12.1, 5.5)
      ctx.lineTo(12.1, 18.5)
      ctx.lineTo(7.6, 14.7)
      ctx.lineTo(4.2, 14.7)
      ctx.closePath()
      ctx.fill()
      ctx.lineWidth = 1.9
      if (kind === "volume-mute") {
        ctx.beginPath(); ctx.moveTo(15.1, 9.2); ctx.lineTo(19.6, 14.8); ctx.stroke()
        ctx.beginPath(); ctx.moveTo(19.6, 9.2); ctx.lineTo(15.1, 14.8); ctx.stroke()
      } else {
        ctx.beginPath(); ctx.arc(12.2, 12, 3.3, -0.85, 0.85, false); ctx.stroke()
        if (kind !== "volume-low") {
          ctx.beginPath(); ctx.arc(12.2, 12, 5.6, -0.9, 0.9, false); ctx.stroke()
        }
        if (kind === "volume") {
          ctx.beginPath(); ctx.arc(12.2, 12, 7.8, -0.92, 0.92, false); ctx.stroke()
        }
      }
    }

    function drawSun(ctx, kind) {
      const rays = kind === "brightness-low" ? 0.55 : kind === "brightness-mid" ? 0.8 : 1
      ctx.beginPath()
      ctx.arc(12, 12, kind === "brightness-low" ? 3.3 : 3.7, 0, Math.PI * 2)
      ctx.fill()
      ctx.lineWidth = 1.9
      const inner = 6.1
      const outer = 6.1 + 3.1 * rays
      for (let i = 0; i < 8; i++) {
        const a = i * Math.PI / 4
        ctx.beginPath()
        ctx.moveTo(12 + Math.cos(a) * inner, 12 + Math.sin(a) * inner)
        ctx.lineTo(12 + Math.cos(a) * outer, 12 + Math.sin(a) * outer)
        ctx.stroke()
      }
    }

    function drawBattery(ctx) {
      const level = root.batteryLevel
      canvas.rr(ctx, 2.6, 7.1, 16.6, 9.8, 2.3)
      ctx.lineWidth = 1.7
      ctx.stroke()
      canvas.rr(ctx, 19.5, 10.1, 2.1, 3.8, 0.8); ctx.fill()
      const fillW = Math.max(level > 0.02 ? 1.4 : 0, 13.4 * level)
      if (fillW > 0) {
        canvas.rr(ctx, 4.2, 8.7, fillW, 6.6, 1.3)
        ctx.fill()
      }
      if (root.batteryCharge) {
        ctx.save()
        ctx.globalCompositeOperation = "destination-out"
        ctx.beginPath()
        ctx.moveTo(12.7, 7.6)
        ctx.lineTo(9.4, 12.5)
        ctx.lineTo(12.1, 12.5)
        ctx.lineTo(11.1, 16.6)
        ctx.lineTo(15.1, 11.2)
        ctx.lineTo(12.3, 11.2)
        ctx.closePath()
        ctx.fill()
        ctx.restore()
        ctx.beginPath()
        ctx.moveTo(12.7, 7.6)
        ctx.lineTo(9.4, 12.5)
        ctx.lineTo(12.1, 12.5)
        ctx.lineTo(11.1, 16.6)
        ctx.lineTo(15.1, 11.2)
        ctx.lineTo(12.3, 11.2)
        ctx.closePath()
        ctx.fill()
      }
    }

    function drawGear(ctx) {
      ctx.save()
      ctx.translate(12, 12)
      ctx.beginPath()
      for (let i = 0; i < 8; i++) {
        const a = i * Math.PI / 4
        ctx.rotate(Math.PI / 4)
        canvas.rr(ctx, -1.55, -9.3, 3.1, 4.4, 0.8)
        ctx.fill()
      }
      ctx.beginPath()
      ctx.arc(0, 0, 6.15, 0, Math.PI * 2)
      ctx.fill()
      ctx.globalCompositeOperation = "destination-out"
      ctx.beginPath()
      ctx.arc(0, 0, 2.55, 0, Math.PI * 2)
      ctx.fill()
      ctx.restore()
    }

    function drawFaceId(ctx) {
      ctx.lineWidth = 1.9
      const c = 5.4
      ctx.beginPath(); ctx.moveTo(4.2, 8.4); ctx.lineTo(4.2, 5.6); ctx.quadraticCurveTo(4.2, 4.2, 5.6, 4.2); ctx.lineTo(8.4, 4.2); ctx.stroke()
      ctx.beginPath(); ctx.moveTo(15.6, 4.2); ctx.lineTo(18.4, 4.2); ctx.quadraticCurveTo(19.8, 4.2, 19.8, 5.6); ctx.lineTo(19.8, 8.4); ctx.stroke()
      ctx.beginPath(); ctx.moveTo(19.8, 15.6); ctx.lineTo(19.8, 18.4); ctx.quadraticCurveTo(19.8, 19.8, 18.4, 19.8); ctx.lineTo(15.6, 19.8); ctx.stroke()
      ctx.beginPath(); ctx.moveTo(8.4, 19.8); ctx.lineTo(5.6, 19.8); ctx.quadraticCurveTo(4.2, 19.8, 4.2, 18.4); ctx.lineTo(4.2, 15.6); ctx.stroke()
      ctx.beginPath(); ctx.arc(9.1, 10.4, 0.85, 0, Math.PI * 2); ctx.fill()
      ctx.beginPath(); ctx.arc(14.9, 10.4, 0.85, 0, Math.PI * 2); ctx.fill()
      ctx.beginPath(); ctx.moveTo(12, 11.2); ctx.lineTo(12, 13.5); ctx.stroke()
      ctx.beginPath(); ctx.arc(12, 14.8, 2.5, 0.25, Math.PI - 0.25, false); ctx.stroke()
    }
  }

  onNameChanged: canvas.requestPaint()
  onColorChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()
  Component.onCompleted: canvas.requestPaint()
}
