import QtQuick

// Hosts the open page inside a notch of ChromeShape. It owns the springs of that notch
// (notchX, notchW, notchH, cornerness) and loads pages on demand. Switching pages retargets the
// same springs, so the panel travels and reshapes while the two pages crossfade.
Item {
  id: root

  property string page: ""
  property var pages: ({})          // name -> { file, corner, anchor, span }
  property bool opposite: false     // stands in the bottom-right corner instead of hanging from the bar
  property real sceneWidth: 0
  property real sceneHeight: 0
  property real restW: 200          // width of the center island
  property real restRightW: 200     // width of the right island
  property real restLeftW: 200      // width of the left island

  property real notchX: 0
  property real notchW: 0
  property real notchH: 0
  property real cornerness: 0
  property real openness: 0

  property var front: slotA
  readonly property var rear: front === slotA ? slotB : slotA
  readonly property Item content: front && front.current ? front.page : null
  readonly property bool shown: page !== ""

  readonly property real edge: Motion.border
  readonly property real inset: Motion.border + Motion.rounding + Motion.panelFlare
  readonly property real floorY: opposite ? sceneHeight - edge : Motion.barHeight
  readonly property real maxW: Math.max(200, sceneWidth - inset * 2)
  readonly property real maxH: Math.max(120, sceneHeight - Motion.barHeight - edge - Motion.panelFlare - 24)

  property real targetX: 0
  property real targetW: 0
  property real targetH: 0
  property string home: ""          // where the last page sat: "center", "corner" or "anchor"

  readonly property real wantW: front ? front.wantWidth : 0
  readonly property real naturalW: front ? front.naturalWidth : 0
  readonly property real wantH: front ? front.wantHeight : 0
  readonly property real anchorX: Visibilities.musicAnchorX

  function spec(name) { return pages[name] || null }

  function sync(fresh) {
    const s = spec(page)
    if (!s || !front.current || wantW <= 0 || wantH <= 0) return
    const corner = opposite || s.corner === true
    // Spanning pages fill everything between the two side islands
    const spanW = sceneWidth - 2 * edge - restLeftW - restRightW
    const span = s.span === true && spanW >= 480
    front.fixedWidth = span ? spanW : 0
    front.limitWidth = corner || s.anchor || span ? 0 : fitBetweenIslands(naturalW)
    const w = wantW, h = wantH
    let x
    if (corner) x = sceneWidth - edge - w
    else if (span) x = edge + restLeftW
    else {
      const mid = s.anchor ? anchorX : sceneWidth / 2
      x = Math.max(inset, Math.min(mid - w / 2, sceneWidth - w - inset))
    }
    targetX = x; targetW = w; targetH = h
    home = corner ? "corner" : s.anchor ? "anchor" : span ? "span" : "center"

    if (fresh) {
      // Grow out of the island underneath
      const r = restRect()
      Motion.snap(root, "notchW", r.w)
      Motion.snap(root, "notchX", r.x)
      Motion.snap(root, "cornerness", corner ? 1 : 0)
    }
    Motion.springTo(root, "notchX", x)
    Motion.springTo(root, "notchW", w)
    Motion.springTo(root, "notchH", h)
    Motion.springTo(root, "cornerness", corner ? 1 : 0, 0.005)
    Motion.springTo(root, "openness", 1, 0.005)
  }

  // Width limit that keeps a clean gap between a wide centered page and both side islands.
  // 0 means no limit; a page that would lose too much keeps its width.
  function fitBetweenIslands(w) {
    const side = Math.max(restLeftW, restRightW)
    const room = Math.floor(sceneWidth - 2 * (edge + side + Motion.panelFlare + Motion.flare + 12))
    return w > room && room >= w * 0.75 ? room : 0
  }

  // The footprint a panel grows from and folds back into. It matches the island exactly, so
  // nothing is left sticking out when the panel's height reaches zero.
  function restRect() {
    if (opposite) return { x: targetX, w: targetW }
    if (home === "center" || home === "span") {
      const w = Math.min(targetW, restW)
      return { x: (sceneWidth - w) / 2, w: w }
    }
    if (home === "corner") {
      const w = Math.min(targetW, restRightW)
      return { x: sceneWidth - edge - w, w: w }
    }
    const w = targetW * 0.6
    return { x: targetX + (targetW - w) / 2, w: w }
  }

  property bool fresh: false

  onPageChanged: change()

  function change() {
    const s = spec(page)
    if (!s) {
      front.hide()
      Motion.springTo(root, "notchH", 0)
      Motion.springTo(root, "openness", 0, 0.005)
      if (!opposite && notchH > 0) {
        const r = restRect()
        Motion.springTo(root, "notchW", r.w)
        Motion.springTo(root, "notchX", r.x)
      }
      return
    }
    fresh = notchH < 4
    if (front.name === page) {
      front.show(page, s.file)
    } else if (rear.name === page || front.name !== "") {
      const next = rear
      front.hide()
      if (next.name !== page) next.clear()
      front = next
      next.show(page, s.file)
    } else {
      front.show(page, s.file)
    }
    relayout()
  }

  // The spring overshoots. A closing panel must stop at zero, or the rebound would push it
  // back out of the bar.
  onNotchHChanged: {
    if (shown || notchH > 0) return
    Motion.snap(root, "notchH", 0)
    Motion.snap(root, "openness", 0)
    if (!opposite) {
      const r = restRect()
      Motion.snap(root, "notchW", r.w)
      Motion.snap(root, "notchX", r.x)
    }
  }

  function relayout() {
    if (!shown || wantW <= 0 || wantH <= 0) return
    sync(fresh)
    fresh = false
  }

  onWantWChanged: Qt.callLater(relayout)
  onNaturalWChanged: Qt.callLater(relayout)
  onRestLeftWChanged: Qt.callLater(relayout)
  onRestRightWChanged: Qt.callLater(relayout)
  onWantHChanged: Qt.callLater(relayout)
  onAnchorXChanged: Qt.callLater(relayout)
  onSceneWidthChanged: Qt.callLater(relayout)
  onSceneHeightChanged: Qt.callLater(relayout)
  Component.onCompleted: if (page !== "") change()

  // Where a point of the open page will be once the panel rests, in scene coordinates
  function restPoint(item, px, py) {
    if (!item || !front) return Qt.point(0, 0)
    const p = front.page ? item.mapToItem(front.page, px, py) : Qt.point(px, py)
    return Qt.point(targetX + p.x, (opposite ? floorY - targetH : floorY) + p.y)
  }

  x: notchX
  y: opposite ? floorY - Math.max(0, notchH) : floorY
  width: Math.max(0, notchW)
  height: Math.max(0, notchH)
  visible: shown || height > 0.5

  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => { wheel.accepted = true } }

  // Plain rectangular clipping. Pages keep their content inside their own padding, which clears
  // the rounded corners without a mask.
  Item {
    anchors.fill: parent
    clip: true

    component Slot: PageSlot {
      maxWidth: root.maxW
      maxHeight: root.maxH
      reveal: Motion.clamp01((root.openness - 0.2) / 0.7)
      x: Motion.lerp((root.width - width) / 2, root.width - width, Motion.clamp01(root.cornerness))
      y: root.opposite ? root.height - height : 0
      transformOrigin: root.opposite ? Item.BottomRight : Item.Top
      scale: 0.94 + 0.06 * Motion.clamp01(root.openness)
    }
    Slot { id: slotA }
    Slot { id: slotB }
  }
}
