import qs
import qs.services
import qs.components
import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel

// The wallpaper picker (content of its popout)
Item {
  id: root

  // Path to the wallpapers directory
  readonly property string wallDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"

  implicitWidth: 1100
  implicitHeight: 200

  // Detached, because this page is destroyed as soon as it closes.
  // Theme.qml watches colors.json, so the colors update on their own once matugen is done.
  function select(path) {
    if (!path) return
    Quickshell.execDetached([
      "sh", "-c",
      'echo "$0" > ~/.cache/current_wall; matugen image "$0" -m dark --source-color-index 0; python3 ~/.config/kitty/shell-colors.py; pkill -USR1 kitty; hyprctl reload; awww img "$0" --transition-type grow',
      path
    ])
    Visibilities.closeAll()
  }

  Connections {
    id: opened1
    target: Visibilities
    Component.onCompleted: Qt.callLater(opened1.onPickerChanged)
    function onPickerChanged() {
      if (!Visibilities.picker) return
      list.currentIndex = 0
      Qt.callLater(() => list.forceActiveFocus())
    }
  }

  ListView {
    id: list
    anchors.fill: parent
    anchors.margins: 14
    orientation: ListView.Horizontal
    spacing: 14
    clip: true
    // Round the clip so a wallpaper cut off at the end of the row keeps a round edge
    layer.enabled: true
    layer.smooth: true
    layer.effect: ShaderEffect {
      fragmentShader: "../shaders/clip.frag.qsb"
      property vector2d size: Qt.vector2d(Math.max(1, list.width), Math.max(1, list.height))
      property real radius: Motion.panelInner(14)
    }
    currentIndex: 0

    cacheBuffer: 500

    // Keep the selected wallpaper on screen while moving with the keys
    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

    Keys.onLeftPressed: decrementCurrentIndex()
    Keys.onRightPressed: incrementCurrentIndex()
    Keys.onReturnPressed: root.select(currentItem ? currentItem.filePath : "")
    Keys.onEnterPressed: root.select(currentItem ? currentItem.filePath : "")
    Keys.onEscapePressed: Visibilities.back()

    model: FolderListModel {
      folder: "file://" + root.wallDir
      nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
      showDirs: false
    }

    delegate: Rectangle {
      required property string filePath
      readonly property bool selected: ListView.isCurrentItem

      width: 240
      height: ListView.view.height
      radius: Motion.panelInner(14)
      color: Theme.surface

      RoundedImage {
        anchors.fill: parent
        radius: parent.radius
        decodeSize: 480
        source: "file://" + parent.filePath
      }

      // Selection highlight, drawn ABOVE the image
      Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.width: 4
        border.color: Theme.accent
        visible: parent.selected || mouse.containsMouse
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.select(parent.filePath)
      }
    }
  }
}

