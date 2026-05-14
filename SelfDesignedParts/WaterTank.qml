import QtQuick 2.12
import QtQuick.Shapes 1.12
Item {
    id: root

    // --- 对外暴露的属性 (供外部修改和绑定) ---
    property double maxLevel: 2.0         // 水池最大量程 (米)
    property double currentLevel: 0.8     // 当前实时水位 (米)
    property string liquidColor: "#1E90FF"// 液体颜色 (默认道奇蓝)
    property string tankName: "原水池"     // 水池名称
    property string tankHatColor: "blue"
    // 内部计算高度的百分比 (加入安全限制，防止数值越界)
    property double fillPercentage: Math.min(Math.max(currentLevel / maxLevel, 0.0), 1.0)

    // 1. 水池外壳 (外边框)
    Rectangle {
        id: tankShell
        width: 60
        height: 100
/*        radius: 5  */            // 圆角设计
        border.color: "black"  // 黑色边框
        border.width: 3
        color: "#F0F0F0"       // 空池子的底色 (浅灰)
        clip: true             // 关键！防止内部水池矩形超出外壳圆角
        anchors.centerIn: parent

        // 2. 液体层
        Rectangle {
            id: liquidFill
            width: parent.width
            // 核心逻辑：高度等于 总高度 * 百分比
            height: parent.height * root.fillPercentage

            // 底部锚定：水总是从底下往上升的
            anchors.bottom: parent.bottom

            // 渐变色：让水池看起来有工业圆柱体的 3D 质感 (可选)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.lighter(root.liquidColor, 1.2) }
                GradientStop { position: 0.5; color: root.liquidColor }
                GradientStop { position: 1.0; color: Qt.darker(root.liquidColor, 1.2) }
            }

            // 灵魂：平滑动画。数据突变时，水位不会闪烁，而是平滑上升或下降
            Behavior on height {
                NumberAnimation {
                    duration: 800 // 动画时间800毫秒
                    easing.type: Easing.OutQuad
                }
            }
        }
    }
    //蓄水池圆弧型盖子
    Shape{
        id:tankHat
        width: 60;
        height: width / 2
        anchors.bottom: tankShell.top
        anchors.left: tankShell.left
        ShapePath {
            strokeWidth: 2
            strokeColor: "grey"
            fillColor: tankHatColor
            startX: 0
            startY:tankHat.height
            PathArc {
                x:tankHat.width;
                y:tankHat.height  ;
                radiusX: y;
                radiusY: y  / 2;
                useLargeArc: false;
            }
        }
    }


    // 3. 数值显示 (显示在水池左侧或内部)
    Rectangle {
        width: 50; height: 20
        color: "lightgreen"
        border.color: "black"
        anchors.right: tankShell.left
        anchors.rightMargin: 5
        anchors.verticalCenter: tankShell.top
        anchors.verticalCenterOffset: tankShell.height /*- liquidFill.height*/ // 跟随液面上下浮动 (可选效果)

        Text {
            anchors.centerIn: parent
            // toFixed(2) 保证显示两位小数，如 "0.80 M"
            text: root.currentLevel.toFixed(3) + " L"
            font.pixelSize: 12
        }
    }
    Rectangle{
        width: 50;height: 20
//        color: "lightblue"
//        border.color: "black"
        anchors.top: tankShell.bottom
        anchors.horizontalCenter: tankShell.horizontalCenter
        Text {
            text: qsTr(tankName)
            font.pixelSize: 14
        }
    }
}
