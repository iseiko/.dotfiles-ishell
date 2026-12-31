import qs
import qs.services
import qs.components
import QtQuick
import Quickshell

// Notification popups (content of the bottom-right notch). The shell is the notification daemon: see
// NotifStore.qml. A popup goes away by itself, the notification stays in the notification center.
Item {
  id: root

  readonly property int count: NotifStore.toastEntries.length

  implicitWidth: 380
  implicitHeight: column.implicitHeight + 28

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
    spacing: 8

    Repeater {
      // objectProp keeps each popup (and its timer) when another one arrives
      model: ScriptModel {
        values: NotifStore.toastEntries
        objectProp: "id"
      }

      delegate: NotificationCard {
        required property var modelData
        width: column.width
        entry: modelData
        toast: true
        radius: Motion.panelInner(14)
      }
    }
  }
}
