import QtQuick
import qs

// An image with rounded corners, drawn by one shader straight from the texture: no mask layer.
Item {
  id: root
  property alias source: img.source
  property alias status: img.status
  property real radius: Motion.controlRadius
  property real blurAmount: 0       // 0 = sharp, 1 = soft backdrop
  property bool squareBottom: false
  property int decodeSize: 0        // fixed decode size; 0 follows the item in coarse steps

  // Coarse steps keep animated sizes from decoding the image again on every frame
  readonly property int _px: decodeSize > 0 ? decodeSize
    : blurAmount > 0 ? 48
    : Math.min(2048, Math.max(64, Math.ceil(Math.max(width, height) * 2 / 128) * 128))

  Image {
    id: img
    visible: false
    asynchronous: true
    sourceSize: Qt.size(root._px, root._px)
  }

  ShaderEffect {
    anchors.fill: parent
    visible: img.status === Image.Ready
    fragmentShader: "../shaders/rounded.frag.qsb"

    readonly property real _ia: img.implicitHeight > 0 ? img.implicitWidth / img.implicitHeight : 1
    readonly property real _ba: root.height > 0 ? root.width / root.height : 1

    property var source: img
    property vector2d size: Qt.vector2d(Math.max(1, root.width), Math.max(1, root.height))
    property vector2d crop: _ia > _ba ? Qt.vector2d(_ba / _ia, 1) : Qt.vector2d(1, _ia / _ba)
    property real radius: root.radius
    property real bottomRadius: root.squareBottom ? 0 : root.radius
    property real blur: root.blurAmount * 0.12
  }
}
