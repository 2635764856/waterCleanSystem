import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtGraphicalEffects 1.12
import QtQml 2.12
Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - 按三大区域传入各状态数量即可，前端自动汇总
    // ==========================================
    property var equipmentData: [
        { area: "预处理区", run: 35, standby: 8, fault: 2 },
        { area: "生化-化学综合处理区", run: 40, standby: 12, fault: 2 },
        { area: "纳滤反渗透膜区 (NF/RO)", run: 15, standby: 5, fault: 1 }
    ]
    // ==========================================

    // 内部计算全厂总计
    property int totalRun: 0
    property int totalStandby: 0
    property int totalFault: 0
    property int totalEquipment: 0

    // 数据更新时重新计算总计并触发饼图重绘
    // 统计全厂运行、待机、故障数量，并触发饼图动画重绘。
    onEquipmentDataChanged: {
        var r = 0, s = 0, f = 0;
        for (var i = 0; i < equipmentData.length; i++) {
            r += equipmentData[i].run;
            s += equipmentData[i].standby;
            f += equipmentData[i].fault;
        }
        totalRun = r; totalStandby = s; totalFault = f;
        totalEquipment = r + s + f;

        // 触发饼图出场动画
        animProgress = 0;
        pieAnim.restart();
    }

    Layout.fillWidth: true
    implicitHeight: 240
    color: "#1A222C"
    radius: 8
    border.color: "#2D3A4B"
    border.width: 1

    layer.enabled: true
    layer.effect: DropShadow { transparentBorder: true; color: "#40000000"; radius: 8; samples: 17 }

    // 初始化计算一次
    // 首次加载时先根据默认数据完成一次统计。
    Component.onCompleted: onEquipmentDataChanged()

    RowLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 30

        // ==========================================
        // 左侧：全厂总计环形饼图
        // ==========================================
        ColumnLayout {
            Layout.preferredWidth: 200
            Layout.fillHeight: true
            spacing: 10

            Text {
                text: "全厂设备综合状态"
                color: "#FFFFFF"
                font.pixelSize: 18
                font.bold: true
                font.family: "Microsoft YaHei"
                Layout.alignment: Qt.AlignHCenter
            }

            // 饼图绘制区
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 140

                // 用于控制饼图加载动画的属性
                property real animProgress: 0.0
                NumberAnimation on animProgress {
                    id: pieAnim
                    to: 1.0; duration: 1200; easing.type: Easing.OutCubic
                }

                // 当动画值变动时通知 Canvas 重绘
                // 动画进度每次推进时都重绘一次 Canvas。
                onAnimProgressChanged: pieCanvas.requestPaint()

                Canvas {
                    id: pieCanvas
                    anchors.fill: parent
                    antialiasing: true

                    // 用 Canvas 手动画出三种状态的环形占比图。
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);

                        var cx = width / 2;
                        var cy = height / 2;
                        var radius = Math.min(width, height) / 2 - 10;
                        var lineWidth = 20; // 环的厚度

                        // 防止总数为0导致的除法报错
                        var sum = Math.max(root.totalEquipment, 1);

                        // 三个状态的比例
                        var pRun = root.totalRun / sum;
                        var pStandby = root.totalStandby / sum;
                        var pFault = root.totalFault / sum;

                        // 当前动画阶段的总弧度
                        var totalArc = 2 * Math.PI * parent.animProgress;
                        var startAngle = -Math.PI / 2; // 12点方向起

                        // 绘制辅助函数
                        // 绘制一段指定占比与颜色的圆弧。
                        function drawSegment(ratio, color) {
                            if (ratio <= 0) return;
                            var arcLength = ratio * totalArc;
                            ctx.beginPath();
                            ctx.arc(cx, cy, radius, startAngle, startAngle + arcLength);
                            ctx.lineWidth = lineWidth;
                            ctx.strokeStyle = color;
                            ctx.stroke();
                            // 留出1度的视觉缝隙，增加科技感
                            startAngle += arcLength + (parent.animProgress === 1.0 ? 0.02 : 0);
                        }

                        // 1. 运行中 (绿)
                        drawSegment(pRun, "#00FF9D");
                        // 2. 待机 (灰)
                        drawSegment(pStandby, "#606D80");
                        // 3. 故障 (红)
                        drawSegment(pFault, "#FF4D4D");
                    }
                }

                // 圆心文字 (总数)
                Column {
                    anchors.centerIn: parent
                    Text { text: "总设备"; color: "#8A94A5"; font.pixelSize: 12; anchors.horizontalCenter: parent.horizontalCenter }
                    Text {
                        text: root.totalEquipment
                        color: "#FFFFFF"; font.pixelSize: 28; font.bold: true; font.family: "Arial"
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }

            // 图例 (运行/待机/故障)
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 15

                Row { spacing: 4; Rectangle { width: 12; height: 12; radius: 6; color: "#00FF9D"; anchors.verticalCenter: parent.verticalCenter } Text { text: "运行 " + root.totalRun; color: "#8A94A5"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter } }
                Row { spacing: 4; Rectangle { width: 12; height: 12; radius: 6; color: "#606D80"; anchors.verticalCenter: parent.verticalCenter } Text { text: "待机 " + root.totalStandby; color: "#8A94A5"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter } }
                Row { spacing: 4; Rectangle { width: 12; height: 12; radius: 6; color: "#FF4D4D"; anchors.verticalCenter: parent.verticalCenter } Text { text: "故障 " + root.totalFault; color: "#FF4D4D"; font.pixelSize: 12; font.bold: root.totalFault > 0; anchors.verticalCenter: parent.verticalCenter } }
            }
        }

        // ==========================================
        // 中间分割线
        // ==========================================
        Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: "#2D3A4B" }

        // ==========================================
        // 右侧：三大区域详细堆叠进度条
        // ==========================================
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            Text {
                text: "三大工区设备明细分布"
                color: "#FFFFFF"
                font.pixelSize: 16
                font.bold: true
                font.family: "Microsoft YaHei"
            }

            Item { Layout.preferredHeight: 5 } // 小间距

            Repeater {
                model: root.equipmentData

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    property int rowTotal: Math.max(modelData.run + modelData.standby + modelData.fault, 1)

                    // 1. 区域名称及数据文本
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: modelData.area; color: "#8A94A5"; font.pixelSize: 14; font.bold: true; Layout.fillWidth: true }
                        Text { text: modelData.run; color: "#00FF9D"; font.pixelSize: 14; font.bold: true }
                        Text { text: "/"; color: "#2D3A4B"; font.pixelSize: 12 }
                        Text { text: modelData.standby; color: "#606D80"; font.pixelSize: 14 }
                        Text { text: "/"; color: "#2D3A4B"; font.pixelSize: 12 }
                        Text { text: modelData.fault; color: modelData.fault>0 ? "#FF4D4D" : "#606D80"; font.pixelSize: 14; font.bold: modelData.fault>0 }
                    }

                    // 2. 堆叠柱状图 (Stacked Bar)
                    Row {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12
                        spacing: 2 // 色块之间的缝隙

                        // 绿色：运行
                        Rectangle {
                            height: parent.height
                            width: (parent.width - 4) * (modelData.run / rowTotal)
                            color: "#00FF9D"
                            radius: 2
                        }
                        // 灰色：待机
                        Rectangle {
                            height: parent.height
                            width: (parent.width - 4) * (modelData.standby / rowTotal)
                            color: "#232D3B" // 底色灰
                            radius: 2
                        }
                        // 红色：故障
                        Rectangle {
                            height: parent.height
                            width: (parent.width - 4) * (modelData.fault / rowTotal)
                            color: "#FF4D4D"
                            radius: 2

                            // 故障色块红光呼吸警告
                            SequentialAnimation on opacity {
                                running: modelData.fault > 0
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.4; duration: 800; easing.type: Easing.InOutQuad }
                                NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutQuad }
                            }
                        }
                    }
                }
            }
            Item { Layout.fillHeight: true } // 底部弹簧占位
        }
    }
}
