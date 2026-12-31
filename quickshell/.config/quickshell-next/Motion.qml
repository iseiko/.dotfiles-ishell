pragma Singleton

import Quickshell
import QtQuick
import "spring.js" as Spring

// The one motion and geometry contract of the shell. Every moving value goes through the same
// spring, driven by a single FrameAnimation that sleeps as soon as everything is at rest.
Singleton {
  id: root

  // ---- Spring -----------------------------------------------------------------
  // Keep in sync with the "easy" spring in hypr/modules/looknfeel.lua.
  // Damping ratio = damping / (2 * sqrt(stiffness * mass)) = 0.73: 90% of the way in ~150 ms,
  // ~3.5% overshoot, at rest in ~370 ms.
  readonly property real mass: 1
  readonly property real stiffness: 320
  readonly property real damping: 26

  // ---- Geometry ---------------------------------------------------------------
  // Nested corners stay concentric: a shape inset by `pad` uses radius outer - pad,
  // so both arcs share a center. Keep looknfeel.lua on the same numbers.
  readonly property int border: 10        // thin sides of the frame and the bridges between islands
  readonly property int barHeight: 40     // height of the three islands of the bar
  readonly property int rounding: 24      // inner corners of the frame
  readonly property int radius: 18        // convex corners of an island at rest
  readonly property int panelRadius: 30   // convex corners of an open panel
  readonly property int flare: 20         // concave curve where an island meets the bridge
  readonly property int panelFlare: 32    // the same curve for an open panel
  readonly property int islandPad: 14     // space between an island's wall and its content
  // Window inset from the frame hole: gaps_out (8) + border_size (2)
  readonly property int windowGap: 10
  readonly property int windowRadius: 14  // rounding - windowGap
  readonly property int controlRadius: 8  // rows, chips and small buttons

  // Radius of a corner that follows a parent of radius `outer`, inset by `pad`.
  // `minimum` keeps a control from going square when the inset eats the whole curve.
  function innerRadius(outer, pad, minimum) {
    const r = outer - pad
    const floor = minimum === undefined ? 0 : minimum
    return r < floor ? floor : r
  }

  // Content inset by `pad` from an open panel
  function panelInner(pad, minimum) {
    return innerRadius(panelRadius, pad, minimum)
  }

  readonly property bool running: clock.running
  property int frame: 0                   // ticks once per animated frame, after all springs moved

  signal settled()

  // Moves obj[prop] to target. Calling it again mid-flight only changes the target: the velocity
  // is kept. `eps` is the distance at which the value counts as resting.
  function springTo(obj, prop, target, eps) {
    if (Spring.to(obj, prop, target, eps)) wake()
  }

  // Jumps there at once and forgets any velocity
  function snap(obj, prop, value) { Spring.snap(obj, prop, value) }

  // Gives a value a push (units per second); it springs back to where it was
  function kick(obj, prop, velocity, eps) {
    Spring.kick(obj, prop, velocity, eps)
    wake()
  }

  function wake() {
    if (clock.running) return
    clock.fresh = true
    clock.running = true
  }

  function velocity(obj, prop) { return Spring.velocity(obj, prop) }

  // Forget every spring of an object that is going away
  function release(obj) { Spring.release(obj) }

  function clamp01(v) { return v < 0 ? 0 : v > 1 ? 1 : v }
  function lerp(a, b, t) { return a + (b - a) * t }

  function resetStats(hz) { Spring.resetStats(hz) }
  function stats() { return Spring.report() }

  FrameAnimation {
    id: clock
    running: false
    property bool fresh: true
    onTriggered: {
      // The first tick after waking can carry the idle time
      let dt = frameTime
      if (fresh || dt <= 0) dt = 1 / 120
      else Spring.record(dt)
      fresh = false
      if (dt > 0.05) dt = 0.05

      Spring.step(dt, root.mass, root.stiffness, root.damping)
      root.frame++
      if (!Spring.active()) {
        running = false
        root.settled()
      }
    }
  }
}
