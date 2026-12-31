import QtQuick

// Padlock whose shackle lifts and swings open.
Item {
  id: root

  property bool opened: false
  property color tint: "#ffffff"
  property real size: 18

  width: size
  height: size * 1.2

  property real lift: opened ? 1 : 0
  Behavior on lift { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
  Behavior on tint { ColorAnimation { duration: 120 } }

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true

    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.clearRect(0, 0, width, height)
      if (width < 2 || height < 2) return

      const s = width / 20
      ctx.save()
      ctx.scale(s, s * (height / width) / 1.2)
      ctx.lineCap = "round"
      ctx.lineJoin = "round"
      ctx.strokeStyle = root.tint
      ctx.fillStyle = root.tint

      // Shackle lifts, then swings out on its left leg.
      ctx.save()
      ctx.translate(0, -3.6 * root.lift)
      ctx.translate(5.2, 11.2)
      ctx.rotate(-16 * root.lift * Math.PI / 180)
      ctx.translate(-5.2, -11.2)
      ctx.lineWidth = 2.3
      ctx.beginPath()
      ctx.moveTo(5.2, 11.4)
      ctx.lineTo(5.2, 7.6)
      ctx.arc(10, 7.6, 4.8, Math.PI, 0, false)
      ctx.lineTo(14.8, 11.4)
      ctx.stroke()
      ctx.restore()

      canvas.body(ctx)
      ctx.restore()
    }

    function body(ctx) {
      const x = 1.2, y = 10.4, w = 17.6, h = 12.2, r = 3.4
      ctx.beginPath()
      ctx.moveTo(x + r, y)
      ctx.arcTo(x + w, y, x + w, y + h, r)
      ctx.arcTo(x + w, y + h, x, y + h, r)
      ctx.arcTo(x, y + h, x, y, r)
      ctx.arcTo(x, y, x + w, y, r)
      ctx.closePath()
      ctx.fill()
    }

    Connections {
      target: root
      function onLiftChanged() { canvas.requestPaint() }
      function onTintChanged() { canvas.requestPaint() }
      function onSizeChanged() { canvas.requestPaint() }
    }
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()
  }
}
