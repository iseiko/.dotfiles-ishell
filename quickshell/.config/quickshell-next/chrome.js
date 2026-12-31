.pragma library

// Builds the inner contour of the chrome (the hole in the frame) as a fixed number of cubic
// segments. The bar's islands and the open panel hang from the top edge; the notification notch
// sits in the bottom-right corner.
//
// The contour is laid out upside down (bar edge at B) and mirrored into place at the end.

var MAX = 72          // cubic segments available in ChromeShape.qml
var K = 0.66          // control point reach: 0.55 is a circle, higher is closer to a squircle

function clamp(v, a, b) { return v < a ? a : v > b ? b : v }
function smooth(a, b, v) { var t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) }

// Union of rectangles standing on the same line -> spans [{x0, x1, h}] from left to right
function envelope(rects, left, right) {
  var xs = [left, right]
  var i, j
  for (i = 0; i < rects.length; i++) {
    xs.push(clamp(rects[i].x0, left, right), clamp(rects[i].x1, left, right))
  }
  xs.sort(function (a, b) { return a - b })
  var spans = []
  for (i = 0; i + 1 < xs.length; i++) {
    var a = xs[i], b = xs[i + 1]
    if (b - a < 0.01) continue
    var m = (a + b) / 2, h = 0
    for (j = 0; j < rects.length; j++) {
      if (rects[j].x0 <= m && rects[j].x1 >= m && rects[j].h > h) h = rects[j].h
    }
    var last = spans[spans.length - 1]
    if (last && Math.abs(last.h - h) < 0.01) last.x1 = b
    else spans.push({ x0: a, x1: b, h: h })
  }
  return spans
}

// A gap narrower than `reach` cannot hold its curves, so it is filled flush with the lower
// neighbour (up to `cap`). Gaps are never filled partway: that leaves a visible step.
function fillValleys(spans, reach, cap) {
  var out = []
  for (var i = 0; i < spans.length; i++) {
    var s = spans[i], h = s.h
    var l = i > 0 ? spans[i - 1].h : Infinity
    var r = i + 1 < spans.length ? spans[i + 1].h : Infinity
    if (l > h && r > h && s.x1 - s.x0 < reach) h = Math.max(h, Math.min(l, r, cap))
    var last = out[out.length - 1]
    if (last && Math.abs(last.h - h) < 0.01) last.x1 = s.x1
    else out.push({ x0: s.x0, x1: s.x1, h: h })
  }
  return out
}

// g: { w, h, border, base, leftBase, centerBase, rightBase, rounding, radius, panelRadius, flare, panelFlare,
//      leftW, centerW, rightW, notchX, notchW, notchH, cornerness, bridge, notifW, notifH,
//      osdX, osdW, osdH }
// Returns { x, y, seg: Float array of 6 * MAX }
function build(g) {
  var L = g.border, R = g.w - g.border, T = g.border, B = g.h - g.border
  var base = Math.max(0, g.base - g.border)     // island height above the bridge
  var leftH = Math.max(0, (g.leftBase > 0 ? g.leftBase : g.base) - g.border)
  var centerH = Math.max(0, (g.centerBase > 0 ? g.centerBase : g.base) - g.border)
  var rightH = Math.max(0, (g.rightBase > 0 ? g.rightBase : g.base) - g.border)
  var pts = []
  function P(x, y, r, rx) {
    var n = pts.length
    if (n && Math.abs(pts[n - 1].x - x) < 0.01 && Math.abs(pts[n - 1].y - y) < 0.01) {
      pts[n - 1].r = Math.max(pts[n - 1].r, r)
      return
    }
    pts.push({ x: x, y: y, r: r, rx: rx || r })
  }

  // ---- edge opposite the bar, with the notification notch
  P(L, T, g.rounding)
  var th = Math.max(0, g.notifH)
  if (th > 0.5 && g.notifW > 1) {
    var tx = Math.max(L + g.rounding, R - g.notifW)
    var grow = smooth(0, 80, th)
    var tr = g.rounding + (g.panelRadius - g.rounding) * grow
    var tf = g.rounding + (g.panelFlare - g.rounding) * grow
    P(tx, T, tf)
    P(tx, T + th, tr)
    P(R, T + th, tf)
  } else {
    P(R, T, g.rounding)
  }

  // ---- bar edge
  var rects = []
  if (g.leftW > 0 && leftH > 0.5) rects.push({ x0: L, x1: L + g.leftW, h: leftH })
  if (g.rightW > 0 && rightH > 0.5) rects.push({ x0: R - g.rightW, x1: R, h: rightH })
  if (g.centerW > 0 && centerH > 0.5) rects.push({ x0: (g.w - g.centerW) / 2, x1: (g.w + g.centerW) / 2, h: centerH })
  var islandH = Math.max(leftH, centerH, rightH, base)
  var nh = Math.max(0, g.notchH)
  if (nh > 0.5 && g.notchW > 1) {
    var x1 = g.notchX + g.notchW
    // cornerness pulls the right wall into the frame
    var c = clamp(g.cornerness, 0, 1)
    if (c > 0.98) x1 = R
    rects.push({ x0: g.notchX, x1: x1, h: Math.max(centerH, base) + nh })
    // Keep a spanning panel attached to both islands while its spring settles
    if (g.bridge && islandH > 0.5) {
      var near = (g.panelFlare + g.flare) * 2
      if (g.notchX - (L + g.leftW) < near && (R - g.rightW) - x1 < near)
        rects.push({ x0: L, x1: R, h: islandH })
    }
  }

  // The compact OSD hangs under the right island
  var oh = Math.max(0, g.osdH || 0)
  var osd = oh > 0.5 && g.osdW > 1 && rightH > 0.5
  if (osd) {
    rects.push({ x0: g.osdX, x1: g.osdX + g.osdW, h: rightH + oh })
  }
  function isOsd(s) {
    return osd && Math.abs(s.h - (rightH + oh)) < 0.01 && s.x0 >= g.osdX - 0.01 && s.x1 <= g.osdX + g.osdW + 0.01
  }

  var spans = fillValleys(envelope(rects, L, R), g.panelFlare + g.flare, islandH)
  var open = smooth(0, 90, nh)
  var conv = g.radius + (g.panelRadius - g.radius) * open
  var conc = g.flare + (g.panelFlare - g.flare) * open

  for (var i = spans.length - 1; i >= 0; i--) {
    var s = spans[i]
    var y = B - s.h
    var tall = s.h > islandH + 0.5
    var cv = tall ? conv : g.radius
    var cc = tall ? conc : g.flare
    var prev = i + 1 < spans.length ? spans[i + 1] : null
    var next = i > 0 ? spans[i - 1] : null

    // Soft S-curves on both sides of the OSD
    var mine = isOsd(s)
    if (mine) {
      P(s.x1, y, oh / 2, oh * 0.95)
      P(s.x0, y, oh / 2, oh * 0.95)
      continue
    }

    // entering from the right
    if (prev && isOsd(prev)) P(s.x1, y, oh / 2, oh * 0.95)
    else if (!prev) P(R, y, tall ? conc : g.rounding)
    else P(s.x1, y, prev.h < s.h ? cv : (prev.h > islandH + 0.5 ? conc : g.flare))
    // leaving to the left
    if (next && isOsd(next)) P(s.x0, y, oh / 2, oh * 0.95)
    else if (!next) P(L, y, tall ? conc : g.rounding)
    else P(s.x0, y, next.h < s.h ? cv : (next.h > islandH + 0.5 ? conc : g.flare))
  }

  for (i = 0; i < pts.length; i++) pts[i].y = g.h - pts[i].y
  return round(pts)
}

// Replaces every corner of the closed orthogonal polygon with a cubic
function round(pts) {
  var n = pts.length, i
  var len = []
  for (i = 0; i < n; i++) {
    var a = pts[i], b = pts[(i + 1) % n]
    len.push(Math.abs(b.x - a.x) + Math.abs(b.y - a.y))
  }
  // Share each edge between its two corners
  var rin = [], rout = []
  for (i = 0; i < n; i++) {
    var j = (i + 1) % n
    var flat = Math.abs(pts[i].y - pts[j].y) < 0.01
    var ra = flat ? pts[i].rx : pts[i].r, rb = flat ? pts[j].rx : pts[j].r, e = len[i]
    if (ra + rb > e) {
      var f = e / (ra + rb)
      ra *= f; rb *= f
    }
    rout[i] = ra
    rin[j] = rb
  }

  var seg = new Array(MAX * 6)
  var k = 0
  function put(ax, ay, bx, by, x, y) {
    if (k >= MAX) return
    var o = k * 6
    seg[o] = ax; seg[o + 1] = ay; seg[o + 2] = bx; seg[o + 3] = by; seg[o + 4] = x; seg[o + 5] = y
    k++
  }
  var sx = 0, sy = 0, cx = 0, cy = 0
  for (i = 0; i < n; i++) {
    var p = pts[i], q = pts[(i + n - 1) % n], nx = pts[(i + 1) % n]
    var li = len[(i + n - 1) % n] || 1, lo = len[i] || 1
    var ix = (p.x - q.x) / li, iy = (p.y - q.y) / li
    var ox = (nx.x - p.x) / lo, oy = (nx.y - p.y) / lo
    var r1 = rin[i], r2 = rout[i]
    var ax = p.x - ix * r1, ay = p.y - iy * r1
    var bx = p.x + ox * r2, by = p.y + oy * r2
    if (i === 0) { sx = ax; sy = ay }
    else if (Math.abs(ax - cx) + Math.abs(ay - cy) > 0.01) line(put, cx, cy, ax, ay)
    put(ax + ix * r1 * K, ay + iy * r1 * K, bx - ox * r2 * K, by - oy * r2 * K, bx, by)
    cx = bx; cy = by
  }
  line(put, cx, cy, sx, sy)
  while (k < MAX) put(sx, sy, sx, sy, sx, sy)
  return { x: sx, y: sy, seg: seg }
}

function line(put, ax, ay, bx, by) {
  var dx = (bx - ax) / 3, dy = (by - ay) / 3
  put(ax + dx, ay + dy, bx - dx, by - dy, bx, by)
}
