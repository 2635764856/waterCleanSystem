import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口】 C++ 传入 QVariantList
    // ==========================================
    property var tableData: [
        { area: "入水存储池", param: "液位", value: 40.4, unit: "m³", status: 0 }, // 0:正常
        { area: "入水存储池", param: "进水流量", value: 125.5, unit: "m³/h", status: 0 },
        { area: "大型杂质过滤网", param: "前后压差", value: 45.2, unit: "kPa", status: 1 }, // 1:警告
        { area: "生化综合处理系统", param: "DO (溶解氧)", value: 2.1, unit: "mg/L", status: 0 },
        { area: "生化综合处理系统", param: "污泥浓度 (MLSS)", value: 3500, unit: "mg/L", status: 0 },
        { area: "纳滤/反渗透系统", param: "进水压力", value: 1.85, unit: "MPa", status: 2 }, // 2:超标/故障
        { area: "出水端", param: "电导率", value: 450, unit: "μS/cm", status: 0 }
    ]
    // ==========================================

    color: "#FFFFFF"
    radius: 4
    border.color: "#E0E4E8" // 极浅的灰色边框，融入你的白底界面
    border.width: 1

    // 内部总布局
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // =================================
        // 1. 标题栏
        // =================================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            color: "#F4F6F8" // 浅灰蓝色背景
            radius: 4

            // 底部直角（覆盖圆角，为了和下面接缝）
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: 4
                color: "#F4F6F8"
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                Text { text: "📊 实时监测数据总览"; font.pixelSize: 15; font.bold: true; color: "#333333"; font.family: "Microsoft YaHei" }
            }
        }

        // =================================
        // 2. 表头 (Header)
        // =================================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            color: "#FFFFFF"
            border.color: "#E0E4E8"
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15; anchors.rightMargin: 15
                spacing: 10

                // 定义列宽分配
                Text { text: "工艺段"; font.bold: true; color: "#666666"; Layout.preferredWidth: 200 }
                Text { text: "监测参数"; font.bold: true; color: "#666666"; Layout.preferredWidth: 150 }
                Text { text: "当前数值"; font.bold: true; color: "#666666"; Layout.fillWidth: true }
                Text { text: "单位"; font.bold: true; color: "#666666"; Layout.preferredWidth: 80 }
                Text { text: "状态"; font.bold: true; color: "#666666"; Layout.preferredWidth: 80; horizontalAlignment: Text.AlignHCenter }
            }
        }

        // =================================
        // 3. 动态数据列表 (List Body)
        // =================================
        ListView {
            id: listView
            Layout.fillWidth: true
            Layout.fillHeight: true // 自动撑满剩余空间
            clip: true              // 内容超出时裁切
            model: root.tableData

            // 滚动条
            ScrollBar.vertical: ScrollBar {
                active: true
            }

            delegate: Rectangle {
                width: listView.width
                height: 40
                // 斑马纹交替颜色：偶数行白，奇数行极浅灰
                color: index % 2 === 0 ? "#FFFFFF" : "#FAFAFC"

                // 底部细线分割
                Rectangle {
                    anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#F0F0F0"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15; anchors.rightMargin: 15
                    spacing: 10

                    // 列1: 工艺段
                    Text {
                        text: modelData.area; color: "#333333"; font.family: "Microsoft YaHei"
                        Layout.preferredWidth: 200
                    }
                    // 列2: 监测参数
                    Text {
                        text: modelData.param; color: "#333333"; font.family: "Microsoft YaHei"
                        Layout.preferredWidth: 150
                    }
                    // 列3: 数值 (加粗，如果是故障状态标红)
                    Text {
                        text: Number(modelData.value).toFixed(2);
                        color: modelData.status === 2 ? "#E53935" : (modelData.status === 1 ? "#F57C00" : "#1E88E5") // 蓝/橙/红
                        font.bold: true; font.family: "Arial"; font.pixelSize: 16
                        Layout.fillWidth: true
                    }
                    // 列4: 单位
                    Text {
                        text: modelData.unit; color: "#888888"; font.family: "Arial"
                        Layout.preferredWidth: 80
                    }
                    // 列5: 状态指示灯
                    Item {
                        Layout.preferredWidth: 80
                        Layout.fillHeight: true

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 5
                            // 状态圆点
                            Rectangle {
                                width: 10; height: 10; radius: 5
                                color: modelData.status === 0 ? "#43A047" : (modelData.status === 1 ? "#FDD835" : "#E53935")
                            }
                            // 状态文字
                            Text {
                                text: modelData.status === 0 ? "正常" : (modelData.status === 1 ? "警告" : "异常")
                                color: modelData.status === 0 ? "#43A047" : (modelData.status === 1 ? "#F9A825" : "#E53935")
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }
}
