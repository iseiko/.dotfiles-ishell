import qs
import qs.services
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// One notification. It is used by the popups (`toast: true`) and by the notification center.
Rectangle {
  id: card

  required property var entry
  property bool toast: false     // the popup version: it hides itself after a few seconds

  // The live notification, if there still is one: it has the action buttons of the app
  readonly property var live: NotifStore.liveFor(entry)
  readonly property bool critical: entry.urgency === NotificationUrgency.Critical
  readonly property string iconSource: {
    if (entry.image !== "") return entry.image
    if (entry.appIcon === "") return ""
    if (entry.appIcon.startsWith("/")) return "file://" + entry.appIcon
    return Quickshell.iconPath(entry.appIcon, true)
  }

  height: content.implicitHeight + 24
  radius: Motion.panelInner(20, Motion.controlRadius)
  color: Theme.surface
  border.width: critical ? 2 : 0
  border.color: Theme.danger

  HoverHandler { id: hover }

  // Popup: it hides by itself (urgent ones stay) but the notification stays in the center.
  // The timer is paused while the mouse is over it.
  Timer {
    running: card.toast && !hover.hovered && !card.critical && card.entry.timeout !== 0
    interval: Math.min(15, card.entry.timeout > 0 ? card.entry.timeout : 6) * 1000
    onTriggered: NotifStore.hideToast(card.entry.id)
  }

  // Popup: click it to hide it
  MouseArea {
    anchors.fill: parent
    enabled: card.toast
    cursorShape: Qt.PointingHandCursor
    onClicked: NotifStore.hideToast(card.entry.id)
  }

  Column {
    id: content
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
    spacing: 10

    Row {
      width: parent.width
      spacing: 12

      RoundedImage {
        width: 40; height: 40
        radius: Motion.innerRadius(card.radius, 12, 6)
        visible: card.iconSource !== ""
        source: card.iconSource
      }

      Column {
        width: parent.width - (card.iconSource !== "" ? 52 : 0)
        spacing: 2

        // The app and how long ago
        Item {
          width: parent.width
          height: appText.implicitHeight

          Text {
            id: appText
            anchors { left: parent.left; right: ago.left; rightMargin: 8 }
            text: card.entry.appName
            color: Theme.muted
            font.pixelSize: 12
            elide: Text.ElideRight
          }
          Text {
            id: ago
            anchors.right: parent.right
            // the little X takes this place when the mouse is over it (center only)
            visible: card.toast || !hover.hovered
            text: NotifStore.ago(card.entry.time)
            color: Theme.muted
            font.pixelSize: 12
          }
        }
        Text {
          width: parent.width
          text: card.entry.summary
          color: Theme.text
          font.pixelSize: 15
          font.bold: true
          wrapMode: Text.Wrap
          maximumLineCount: 2
          elide: Text.ElideRight
        }
        Text {
          width: parent.width
          visible: text !== ""
          text: card.entry.body
          color: Theme.subtext
          font.pixelSize: 13
          textFormat: Text.StyledText
          wrapMode: Text.Wrap
          maximumLineCount: 3
          elide: Text.ElideRight
        }
      }
    }

    // The buttons of the app (reply, open...). They only exist while the notification is alive.
    Row {
      spacing: 8
      visible: card.live !== null && card.live.actions.length > 0

      Repeater {
        model: card.live ? card.live.actions : []

        delegate: Rectangle {
          required property var modelData
          height: 28
          width: actionText.implicitWidth + 24
          radius: Motion.controlRadius
          color: actionMouse.containsMouse ? Theme.accent : Theme.tint(0.32)

          Text {
            id: actionText
            anchors.centerIn: parent
            text: parent.modelData.text
            color: actionMouse.containsMouse ? Theme.base : Theme.accent
            font.pixelSize: 13
          }
          MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.modelData.invoke()
          }
        }
      }
    }
  }

  // Center: a small X to remove this one, it shows when the mouse is over the notification
  Rectangle {
    visible: !card.toast && hover.hovered
    anchors { right: parent.right; top: parent.top; rightMargin: 8; topMargin: 8 }
    width: 24; height: 24; radius: 12
    color: closeMouse.containsMouse ? Theme.overlay : Theme.tint(0.32)

    Text {
      anchors.centerIn: parent
      text: "\u00d7"   // ×
      color: Theme.text
      font.pixelSize: 17
    }
    MouseArea {
      id: closeMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: NotifStore.remove(card.entry)
    }
  }
}
