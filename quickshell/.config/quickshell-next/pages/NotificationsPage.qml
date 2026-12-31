import qs
import qs.services
import qs.components
import QtQuick
import Quickshell

// The notification center (content of its popout): everything that arrived, grouped by app.
Item {
  id: root

  implicitWidth: 400
  implicitHeight: column.implicitHeight + 40

  // The list as rows: a title for each app, then its notifications
  readonly property var rows: {
    const groups = {}
    const order = []
    for (const e of NotifStore.items) {
      const key = e.appName || "Other"
      if (!groups[key]) {
        groups[key] = []
        order.push(key)
      }
      groups[key].push(e)
    }

    const list = []
    for (const key of order) {
      list.push({ key: "group:" + key, group: true, name: key, count: groups[key].length })
      for (const e of groups[key]) list.push({ key: e.id, group: false, entry: e })
    }
    return list
  }

  Keys.onEscapePressed: Visibilities.back()

  // Every time it opens: take the keyboard (for Esc) and update the "5 min ago"
  Connections {
    id: opened1
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened1.onNotificationsChanged)
    function onNotificationsChanged() {
      if (!Visibilities.notifications) return
      NotifStore.now = Date.now()
      Qt.callLater(() => root.forceActiveFocus())
    }
  }

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
    spacing: 12

    // Title and clear all
    Item {
      width: parent.width
      height: 30

      Text {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: "Notifications"
        color: Theme.text
        font.pixelSize: 18
        font.bold: true
      }
      SmallButton {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        visible: NotifStore.items.length > 0
        text: "Clear all"
        onClicked: NotifStore.clearAll()
      }
    }

    // Do not disturb
    Rectangle {
      width: parent.width
      height: 48
      radius: Motion.panelInner(20, Motion.controlRadius)
      color: Theme.surface

      Column {
        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
        Text {
          text: "Do not disturb"
          color: Theme.text
          font.pixelSize: 14
        }
        Text {
          text: NotifStore.dnd ? "No popups, they go here" : "Popups are shown"
          color: NotifStore.dnd ? Theme.accent : Theme.muted
          font.pixelSize: 11
        }
      }
      SwitchButton {
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        checked: NotifStore.dnd
        onToggled: NotifStore.dnd = !NotifStore.dnd
      }
    }

    Text {
      width: parent.width
      visible: NotifStore.items.length === 0
      topPadding: 24
      bottomPadding: 24
      horizontalAlignment: Text.AlignHCenter
      text: "No notifications"
      color: Theme.muted
      font.pixelSize: 14
    }

    ListView {
      id: list
      width: parent.width
      height: Math.min(contentHeight, 440)
      visible: NotifStore.items.length > 0
      clip: true
      spacing: 8
      boundsBehavior: Flickable.StopAtBounds

      // objectProp keeps the rows when one is added or removed
      model: ScriptModel {
        values: root.rows
        objectProp: "key"
      }

      delegate: Item {
        id: row
        required property var modelData

        width: ListView.view.width
        height: loader.item ? loader.item.height : 0

        Loader {
          id: loader
          width: parent.width
          sourceComponent: row.modelData.group ? groupTitle : card
        }

        // The title of an app: its name, how many, and a button to clear only that app
        Component {
          id: groupTitle
          Item {
            width: row.width
            height: 34

            Text {
              anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
              text: row.modelData.name.toUpperCase() + "   " + row.modelData.count
              color: Theme.muted
              font.pixelSize: 11
              font.bold: true
              font.letterSpacing: 0.5
            }
            SmallButton {
              anchors { right: parent.right; verticalCenter: parent.verticalCenter }
              height: 24
              text: "Clear"
              onClicked: NotifStore.removeApp(row.modelData.name)
            }
          }
        }

        Component {
          id: card
          NotificationCard {
            width: row.width
            entry: row.modelData.entry
            radius: Motion.panelInner(20, Motion.controlRadius)
          }
        }
      }
    }
  }
}
