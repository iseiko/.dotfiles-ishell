import QtQuick

// Declarative handle on Motion: `value` follows `to` on the shared spring.
QtObject {
  id: spring
  property real to: 0
  property real value: 0
  property real eps: 0
  property bool ready: false

  onToChanged: if (ready) Motion.springTo(spring, "value", to, eps)
  Component.onCompleted: {
    value = to
    ready = true
  }
  Component.onDestruction: Motion.release(spring)
}
