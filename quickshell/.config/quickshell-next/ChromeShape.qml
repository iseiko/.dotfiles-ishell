import QtQuick
import QtQuick.Shapes
import "chrome.js" as Geo

// The whole silhouette in one path: the outer edge of the screen minus the inner contour
// (odd-even fill). The inner contour carries the frame, the three islands of the bar, the panel
// that grows out of them and the notification notch. No mask, no offscreen layer.
Shape {
  id: root

  property color color: Theme.base
  property real base: Motion.barHeight   // height of the islands
  property real leftBase: 0              // 0 = use base; lock screen retracts the side islands
  property real centerBase: 0
  property real rightBase: 0

  // Islands at rest (0 hides one)
  property real leftW: 0
  property real centerW: 0
  property real rightW: 0

  // The panel. notchH is measured below the bottom of the bar.
  property real notchX: 0
  property real notchW: 0
  property real notchH: 0
  property real cornerness: 0            // 0 = free on the bar, 1 = against the right wall
  property bool bridge: false            // join the panel to both side islands

  // Compact OSD under the right island
  property real osdX: 0
  property real osdW: 0
  property real osdH: 0

  // Notification notch in the bottom-right corner
  property real notifW: 0
  property real notifH: 0

  preferredRendererType: Shape.CurveRenderer

  readonly property var _curves: [c0, c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12, c13, c14, c15, c16, c17, c18, c19, c20, c21, c22, c23, c24, c25, c26, c27, c28, c29, c30, c31, c32, c33, c34, c35, c36, c37, c38, c39, c40, c41, c42, c43, c44, c45, c46, c47, c48, c49, c50, c51, c52, c53, c54, c55, c56, c57, c58, c59, c60, c61, c62, c63, c64, c65, c66, c67, c68, c69, c70, c71]
  property var _last: null
  property bool _queued: false
  property bool _ready: false

  readonly property real _key: width + height * 3 + base * 7 + leftW * 11 + centerW * 13 + rightW * 17
    + notchX * 19 + notchW * 23 + notchH * 29 + cornerness * 31 + notifW * 37 + notifH * 41 + (bridge ? 43 : 0)
    + osdX * 47 + osdW * 53 + osdH * 59 + leftBase * 61 + centerBase * 67 + rightBase * 71

  // Several inputs change in the same frame: rebuild once
  on_KeyChanged: {
    if (!_ready || _queued) return
    _queued = true
    Qt.callLater(rebuild)
  }
  Component.onCompleted: { _ready = true; rebuild() }

  function rebuild() {
    _queued = false
    if (width <= 0 || height <= 0) return
    const g = Geo.build({
      w: width, h: height, border: Motion.border, base: base,
      leftBase: leftBase, centerBase: centerBase, rightBase: rightBase,
      rounding: Motion.rounding, radius: Motion.radius, panelRadius: Motion.panelRadius,
      flare: Motion.flare, panelFlare: Motion.panelFlare,
      leftW: leftW, centerW: centerW, rightW: rightW,
      notchX: notchX, notchW: notchW, notchH: notchH, cornerness: cornerness, bridge: bridge,
      notifW: notifW, notifH: notifH,
      osdX: osdX, osdW: osdW, osdH: osdH
    })
    hole.x = g.x
    hole.y = g.y
    const s = g.seg, o = _last
    for (let i = 0; i < Geo.MAX; i++) {
      const j = i * 6
      if (o && o[j] === s[j] && o[j + 1] === s[j + 1] && o[j + 2] === s[j + 2]
            && o[j + 3] === s[j + 3] && o[j + 4] === s[j + 4] && o[j + 5] === s[j + 5]) continue
      const c = _curves[i]
      c.control1X = s[j]; c.control1Y = s[j + 1]
      c.control2X = s[j + 2]; c.control2Y = s[j + 3]
      c.x = s[j + 4]; c.y = s[j + 5]
    }
    _last = s
  }

  ShapePath {
    strokeWidth: -1
    fillColor: root.color
    fillRule: ShapePath.OddEvenFill
    startX: 0
    startY: 0

    PathLine { x: root.width; y: 0 }
    PathLine { x: root.width; y: root.height }
    PathLine { x: 0; y: root.height }
    PathLine { x: 0; y: 0 }

    PathMove { id: hole }
      PathCubic { id: c0 }
      PathCubic { id: c1 }
      PathCubic { id: c2 }
      PathCubic { id: c3 }
      PathCubic { id: c4 }
      PathCubic { id: c5 }
      PathCubic { id: c6 }
      PathCubic { id: c7 }
      PathCubic { id: c8 }
      PathCubic { id: c9 }
      PathCubic { id: c10 }
      PathCubic { id: c11 }
      PathCubic { id: c12 }
      PathCubic { id: c13 }
      PathCubic { id: c14 }
      PathCubic { id: c15 }
      PathCubic { id: c16 }
      PathCubic { id: c17 }
      PathCubic { id: c18 }
      PathCubic { id: c19 }
      PathCubic { id: c20 }
      PathCubic { id: c21 }
      PathCubic { id: c22 }
      PathCubic { id: c23 }
      PathCubic { id: c24 }
      PathCubic { id: c25 }
      PathCubic { id: c26 }
      PathCubic { id: c27 }
      PathCubic { id: c28 }
      PathCubic { id: c29 }
      PathCubic { id: c30 }
      PathCubic { id: c31 }
      PathCubic { id: c32 }
      PathCubic { id: c33 }
      PathCubic { id: c34 }
      PathCubic { id: c35 }
      PathCubic { id: c36 }
      PathCubic { id: c37 }
      PathCubic { id: c38 }
      PathCubic { id: c39 }
      PathCubic { id: c40 }
      PathCubic { id: c41 }
      PathCubic { id: c42 }
      PathCubic { id: c43 }
      PathCubic { id: c44 }
      PathCubic { id: c45 }
      PathCubic { id: c46 }
      PathCubic { id: c47 }
      PathCubic { id: c48 }
      PathCubic { id: c49 }
      PathCubic { id: c50 }
      PathCubic { id: c51 }
      PathCubic { id: c52 }
      PathCubic { id: c53 }
      PathCubic { id: c54 }
      PathCubic { id: c55 }
      PathCubic { id: c56 }
      PathCubic { id: c57 }
      PathCubic { id: c58 }
      PathCubic { id: c59 }
      PathCubic { id: c60 }
      PathCubic { id: c61 }
      PathCubic { id: c62 }
      PathCubic { id: c63 }
      PathCubic { id: c64 }
      PathCubic { id: c65 }
      PathCubic { id: c66 }
      PathCubic { id: c67 }
      PathCubic { id: c68 }
      PathCubic { id: c69 }
      PathCubic { id: c70 }
      PathCubic { id: c71 }
  }
}
