// Arrow.qml （保存为一个独立的文件，方便到处复用）
import QtQuick 2.12
import QtQuick.Shapes 1.12

Item {
    id: arrowRoot
    width: 20
    height: 20

    // 暴露一个属性，方便外面改颜色
    property color arrowColor: "purple"

    Shape {
        anchors.fill: parent
        ShapePath {
            strokeWidth: 8
            strokeColor: arrowRoot.arrowColor
            fillColor:"purple" /*arrowRoot.arrowColor*/  // 箭头一般是实心的

            // 画一个向右指的实心三角形 ▶
            // 起点：左上
            startX: 0; startY: 0
            // 连到：最右边正中间 (尖端)
            PathLine { x: 20; y: 10 }
            // 连到：左下
            PathLine { x: 0; y: 20 }
            // 连回：左上闭合
            PathLine { x: 0; y: 0 }
        }
    }
}
