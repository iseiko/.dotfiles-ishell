.pragma library

// Damped harmonic oscillator, solved in closed form. The result does not depend on the frame rate
// and stays stable after a long frame. A track keeps its velocity when its target changes.

var tracks = []
var stats = { frames: 0, total: 0, worst: 0, slow: 0, budget: 1 / 60 }

function find(obj, prop) {
  for (var i = 0; i < tracks.length; i++) {
    if (tracks[i].obj === obj && tracks[i].prop === prop) return tracks[i]
  }
  return null
}

function drop(track) {
  var i = tracks.indexOf(track)
  if (i >= 0) tracks.splice(i, 1)
}

function to(obj, prop, target, eps) {
  var t = find(obj, prop)
  if (t) {
    t.target = target
    if (eps) t.eps = eps
    return true
  }
  var x = obj[prop]
  if (x === target) return false
  // Normalized values (0..1) need a finer rest threshold than pixels
  var e = eps || ((Math.abs(target) <= 2 && Math.abs(x) <= 2) ? 0.002 : 0.25)
  tracks.push({ obj: obj, prop: prop, x: x, v: 0, target: target, eps: e })
  return true
}

function snap(obj, prop, value) {
  var t = find(obj, prop)
  if (t) drop(t)
  obj[prop] = value
}

function kick(obj, prop, velocity, eps) {
  var t = find(obj, prop)
  if (!t) {
    var x = obj[prop]
    t = { obj: obj, prop: prop, x: x, v: 0, target: x, eps: eps || 0.25 }
    tracks.push(t)
  }
  t.v += velocity
}

function velocity(obj, prop) {
  var t = find(obj, prop)
  return t ? t.v : 0
}

function release(obj) {
  tracks = tracks.filter(function (t) { return t.obj !== obj })
}

function active() { return tracks.length > 0 }

// Advances one track by dt seconds. Returns true while it is still moving.
function advance(t, dt, mass, k, c) {
  var w = Math.sqrt(k / mass)
  var z = c / (2 * Math.sqrt(k * mass))
  var d = t.x - t.target
  var v = t.v
  var nd, nv

  if (z < 0.9999) {
    var a = z * w
    var wd = w * Math.sqrt(1 - z * z)
    var e = Math.exp(-a * dt)
    var cs = Math.cos(wd * dt)
    var sn = Math.sin(wd * dt)
    var b = (v + a * d) / wd
    nd = e * (d * cs + b * sn)
    nv = e * ((b * wd - a * d) * cs - (d * wd + a * b) * sn)
  } else if (z <= 1.0001) {
    var e2 = Math.exp(-w * dt)
    var b2 = v + w * d
    nd = e2 * (d + b2 * dt)
    nv = e2 * (v - w * b2 * dt)
  } else {
    var s = w * Math.sqrt(z * z - 1)
    var r1 = -z * w + s
    var r2 = -z * w - s
    var c2 = (v - r1 * d) / (r2 - r1)
    var c1 = d - c2
    var e3 = Math.exp(r1 * dt), e4 = Math.exp(r2 * dt)
    nd = c1 * e3 + c2 * e4
    nv = c1 * r1 * e3 + c2 * r2 * e4
  }

  if (Math.abs(nd) < t.eps && Math.abs(nv) < t.eps * 10) {
    t.x = t.target
    t.v = 0
    return false
  }
  t.x = t.target + nd
  t.v = nv
  return true
}

function step(dt, mass, k, c) {
  var done = []
  var list = tracks.slice()
  for (var i = 0; i < list.length; i++) {
    var t = list[i]
    if (tracks.indexOf(t) < 0) continue
    var moving = advance(t, dt, mass, k, c)
    if (!moving) { drop(t); done.push(t) }
    try {
      t.obj[t.prop] = t.x
    } catch (err) {
      drop(t)   // the object was destroyed mid-flight
    }
  }
  return done
}

function record(dt) {
  if (dt <= 0) return
  stats.frames++
  stats.total += dt
  if (dt > stats.worst) stats.worst = dt
  if (dt > stats.budget * 1.5) stats.slow++
}

function resetStats(hz) {
  stats = { frames: 0, total: 0, worst: 0, slow: 0, budget: 1 / (hz || 60) }
}

function report() {
  return JSON.stringify({
    frames: stats.frames,
    avgMs: stats.frames ? +(stats.total / stats.frames * 1000).toFixed(2) : 0,
    worstMs: +(stats.worst * 1000).toFixed(2),
    slowFrames: stats.slow,
    budgetMs: +(stats.budget * 1000).toFixed(2)
  })
}
