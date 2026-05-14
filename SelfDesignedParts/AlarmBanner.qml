import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtGraphicalEffects 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - 传入字符串数组即可
    // 示例: ["1号提升泵过载停机", "出水 COD 超标预警", "鼓风机通信中断"]
    // ==========================================
    property var alarmList: []
    // ==========================================

    // 内部状态衍生属性
    property bool hasAlarm: alarmList.length > 0
    property string combinedAlarmText: ""

    // 把告警列表拼成跑马灯文本；没有告警时显示静态正常提示。
    function refreshAlarmText() {
        if (hasAlarm) {
            var tempStr = ""
            for (var i = 0; i < alarmList.length; i++) {
                tempStr += "⚠️ " + alarmList[i] + "        |        "
            }
            combinedAlarmText = tempStr
            scrollAnim.restart()
        } else {
            combinedAlarmText = "✅ 全厂设备及水质系统运行正常，无活跃报警。"
            scrollAnim.stop()
        }
    }

    Layout.fillWidth: true
    Layout.preferredHeight: 36 // 紧凑的横幅高度

    // 根据状态改变颜色：无报警时暗绿色，有报警时暗红色
    color: hasAlarm ? "#2A0A0A" : "#0A2A1A"
    border.color: hasAlarm ? "#FF4D4D" : "#00FF9D"
    border.width: 1
    radius: 4

    // 监听后端数据变化，拼接报警文本
    // 告警列表变化或组件初次加载时都要重建滚动文本。
    onAlarmListChanged: refreshAlarmText()
    Component.onCompleted: refreshAlarmText()

    // 跑马灯显示区 (使用 clip 裁剪溢出部分)
    Item {
        anchors.fill: parent
        anchors.margins: 1 // 避开边框
        clip: true

        Text {
            id: scrollText
            text: root.combinedAlarmText
            color: root.hasAlarm ? "#FF4D4D" : "#00FF9D"
            font.pixelSize: 16
            font.bold: root.hasAlarm
            font.family: "Microsoft YaHei"

            // 垂直居中
            anchors.verticalCenter: parent.verticalCenter

            // 没有报警时，文字靠左静态显示；有报警时初始在最右侧等待滚动
            x: root.hasAlarm ? parent.width : 15

            // 跑马灯动画
            NumberAnimation on x {
                id: scrollAnim
                // 仅在有报警时运行
                running: root.hasAlarm

                // 起点：容器的最右侧；终点：文字的负宽度（完全滚出左侧）
                from: scrollText.parent.width
                to: -scrollText.contentWidth

                // 核心算法：确保滚动速度恒定。
                // 设定速度为 60 像素/秒。时间(毫秒) = 距离 / 速度 * 1000
                // 距离 = 容器宽度 + 文字总宽度
                duration: ((scrollText.parent.width + scrollText.contentWidth) / 60) * 1000

                loops: Animation.Infinite
            }

            // 发光效果，增加危险警示感
            layer.enabled: root.hasAlarm
            layer.effect: Glow {
                color: "#80FF4D4D"
                radius: 4
                samples: 8
            }
        }
    }
}
