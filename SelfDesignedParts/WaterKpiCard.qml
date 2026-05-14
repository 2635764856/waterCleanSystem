import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtGraphicalEffects 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - C++后端只需修改这些属性即可更新界面
    // ==========================================
    property string dailyInflow: "0.0"       // 今日进水量
    property string totalProcessed: "0.0"    // 累计处理量
    property real designCapacity: 500.0      // 设计处理量 (吨/天)
    property real currentLoadRate: 0.0       // 当前负荷率 (0.0 - 100.0)
    // ==========================================

    // 组件基础属性
    Layout.fillWidth: true                   // 允许外部布局拉伸宽度
    implicitHeight: 120                      // 推荐默认高度
    color: "#1A222C"                         // 工业风深色背景
    radius: 8
    border.color: "#2D3A4B"
    border.width: 1

    // 阴影效果，增加科技感
    layer.enabled: true
    layer.effect: DropShadow {
        transparentBorder: true
        color: "#40000000"
        radius: 8
        samples: 17
    }

    // 主体布局
    RowLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 40

        // 1. 今日进水量模块
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: "今日进水量 (吨)"
                color: "#8A94A5"
                font.pixelSize: 16
                font.family: "Microsoft YaHei"
            }

            Text {
                text: root.dailyInflow
                color: "#00E5FF" // 水蓝色，符合水处理主题
                font.pixelSize: 36
                font.bold: true
                font.family: "Arial"
                // 添加发光效果
                layer.enabled: true
                layer.effect: Glow {
                    color: "#4000E5FF"
                    radius: 5
                    samples: 10
                }
            }
        }

        // 分割线
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: "#2D3A4B"
        }

        // 2. 累计处理量模块
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: "累计处理量 (万吨)"
                color: "#8A94A5"
                font.pixelSize: 16
                font.family: "Microsoft YaHei"
            }

            Text {
                text: root.totalProcessed
                color: "#00FF9D" // 环保绿
                font.pixelSize: 36
                font.bold: true
                font.family: "Arial"
                layer.enabled: true
                layer.effect: Glow {
                    color: "#4000FF9D"
                    radius: 5
                    samples: 10
                }
            }
        }

        // 分割线
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: "#2D3A4B"
        }

        // 3. 系统负荷率模块 (水环进度条 + 文本)
        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            spacing: 20

            // 水环进度条 (自定义 Canvas)
            Item {
                id: gaugeContainer
                Layout.preferredWidth: 80
                Layout.preferredHeight: 80

                // 用于平滑动画的内部属性
                property real animatedLoadRate: 0.0
                Behavior on animatedLoadRate {
                    NumberAnimation { duration: 800; easing.type: Easing.OutCubic }
                }

                // 监听外部数据变化，触发动画
                onParentChanged: animatedLoadRate = root.currentLoadRate
                Connections {
                    target: root
                    onCurrentLoadRateChanged: gaugeContainer.animatedLoadRate = root.currentLoadRate
                }

                Canvas {
                    id: canvas
                    anchors.fill: parent
                    antialiasing: true

                    // 当动画值改变时，重绘 Canvas
                    Connections {
                        target: gaugeContainer
                        onAnimatedLoadRateChanged: canvas.requestPaint()
                    }

                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);

                        var centerX = width / 2;
                        var centerY = height / 2;
                        var radius = Math.min(width, height) / 2 - 8;

                        // 绘制底环
                        ctx.beginPath();
                        ctx.arc(centerX, centerY, radius, 0, 2 * Math.PI);
                        ctx.lineWidth = 8;
                        ctx.strokeStyle = "#2D3A4B";
                        ctx.lineCap = "round";
                        ctx.stroke();

                        // 绘制进度水环
                        ctx.beginPath();
                        var startAngle = -Math.PI / 2; // 从12点钟方向开始
                        var progress = gaugeContainer.animatedLoadRate / 100.0;
                        var endAngle = startAngle + (progress * 2 * Math.PI);
                        ctx.arc(centerX, centerY, radius, startAngle, endAngle);
                        ctx.lineWidth = 8;

                        // 根据负荷率改变颜色 (大于90%报警变红，否则为蓝色)
                        ctx.strokeStyle = gaugeContainer.animatedLoadRate > 90.0 ? "#FF4D4D" : "#00E5FF";
                        ctx.lineCap = "round";
                        ctx.stroke();
                    }
                }

                // 中心百分比文字
                Text {
                    anchors.centerIn: parent
                    text: Math.round(gaugeContainer.animatedLoadRate) + "%"
                    color: "#FFFFFF"
                    font.pixelSize: 18
                    font.bold: true
                    font.family: "Arial"
                }
            }

            // 负荷率说明文本
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 5

                Text {
                    text: "当前运行负荷"
                    color: "#FFFFFF"
                    font.pixelSize: 18
                    font.bold: true
                    font.family: "Microsoft YaHei"
                }

                Text {
                    text: "设计处理量: " + root.designCapacity + " 吨/天"
                    color: "#8A94A5"
                    font.pixelSize: 14
                    font.family: "Microsoft YaHei"
                }
            }
        }
    }
}
