import qs
import qs.services
import qs.components
import QtQuick

// The keyboard layout list (content of its popout)
Item {
  id: root

  implicitWidth: 300
  implicitHeight: column.implicitHeight + 40

  function choose(layout) {
    if (!layout) return
    KbLayout.select(layout.index)
    Visibilities.closeAll()
  }

  Keys.onEscapePressed: Visibilities.back()
  Keys.onUpPressed: list.decrementCurrentIndex()
  Keys.onDownPressed: list.incrementCurrentIndex()
  Keys.onReturnPressed: root.choose(KbLayout.layouts[list.currentIndex])
  Keys.onEnterPressed: root.choose(KbLayout.layouts[list.currentIndex])

  // Every time it opens: read the layouts again, start on the active one, and take the keyboard
  Connections {
    id: opened1
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened1.onKblayoutChanged)
    function onKblayoutChanged() {
      if (!Visibilities.kblayout) return
      KbLayout.refresh()
      list.currentIndex = KbLayout.current
      Qt.callLater(() => root.forceActiveFocus())
    }
  }

  Column {
    id: column
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
    spacing: 10

    Text {
      text: "KEYBOARD LAYOUT"
      color: Theme.muted
      font.pixelSize: 11
      font.bold: true
    }

    ListView {
      id: list
      width: parent.width
      height: Math.min(contentHeight, 260)
      clip: true
      spacing: 4
      boundsBehavior: Flickable.StopAtBounds
      model: KbLayout.layouts

      delegate: Rectangle {
        id: row
        required property var modelData

        readonly property bool inUse: modelData.index === KbLayout.current

        width: ListView.view.width
        height: 50
        radius: Motion.panelInner(20, Motion.controlRadius)
        // the cursor of the keyboard (arrows) or the mouse
        color: ListView.isCurrentItem || mouse.containsMouse ? Theme.overlay : "transparent"
        border.width: inUse ? 1 : 0
        border.color: Theme.accent
        Behavior on color { ColorAnimation { duration: 120 } }

        // The short name, like on the bar
        Rectangle {
          id: badge
          anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
          width: 42; height: 28; radius: Motion.innerRadius(row.radius, 10, 4)
          color: row.inUse ? Theme.accent : Theme.surface

          Text {
            anchors.centerIn: parent
            text: row.modelData.label
            color: row.inUse ? Theme.base : Theme.text
            font.pixelSize: 13
            font.bold: true
          }
        }

        Text {
          anchors {
            left: badge.right; leftMargin: 12
            right: dot.left; rightMargin: 8
            verticalCenter: parent.verticalCenter
          }
          text: KbLayout.nameOf(row.modelData)
          color: row.inUse ? Theme.accent : Theme.text
          font.pixelSize: 14
          font.bold: row.inUse
          elide: Text.ElideRight
        }

        // A dot marks the layout in use
        Rectangle {
          id: dot
          anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
          width: 8; height: 8; radius: 4
          color: Theme.accent
          visible: row.inUse
        }

        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.choose(row.modelData)
        }
      }
    }

    Text {
      width: parent.width
      text: "Click the layout on the bar to go to the next one"
      color: Theme.muted
      font.pixelSize: 12
      wrapMode: Text.Wrap
    }
  }
}
