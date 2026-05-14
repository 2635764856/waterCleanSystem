import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtCharts 2.3
import QtQml 2.12
Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】
    // ==========================================
    property real targetTemp: 35.0   // 理想中温厌氧值 (℃)

    // 接口：接收 14 个点的数据 (模拟过去14小时的温度微调)
    // 故意模拟一些波动：34.5, 35.2, 35.0, 34.8, 33.5(掉温报警)...
    property var tempDataList: [34.5, 34.8, 35.1, 35.0, 34.9, 35.2, 35.5, 34.2, 33.5, 34.0, 34.8, 35.0, 35.1, 34.9]

    // 温度序列变化后立即刷新图表。
    onTempDataListChanged: updateChartData()

    Layout.fillWidth: true
    Layout.fillHeight: true
    color: "#FFFFFF"
    radius: 8
    border.color: "#D0D7DE"
    border.width: 1
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 10

        // --- 头部标题区 (居中设计) ---
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 5

            Text {
                text: "UASB 厌氧塔温度历史趋势"
                font.pixelSize: 20
                font.bold: true; color: "#2C3E50"
                font.family: "Microsoft YaHei"
                Layout.alignment: Qt.AlignHCenter
            }
            Text {
                text: "中温厌氧核心点 (目标: 35℃) | 纵轴已放大以监测微小波动"
                font.pixelSize: 14
                color: "#7F8C8D"; font.family: "Microsoft YaHei"
                Layout.alignment: Qt.AlignHCenter
            }
        }

        // --- 图表展示区 ---
        ChartView {
            id: chartView
            Layout.fillWidth: true
            Layout.fillHeight: true
            antialiasing: true
            backgroundColor: "transparent"
            legend.visible: false

            // X 轴：时间 (小时)
            ValueAxis {
                id: axisX
                min: 1
                max: 14
                titleText: "时间 (小时)"
                titleFont.pixelSize: 13
                tickCount: 7
                labelFormat: "%.0f"
                labelsColor: "#555555"
                labelsFont.pixelSize: 13
            }

            // Y 轴：温度 (🌟 重点：不从0开始，范围 20 - 45)
            ValueAxis {
                id: axisY
                min: 20
                max: 45
                titleText: "温度 (℃)"
                titleFont.pixelSize: 13
                labelsColor: "#555555"
                labelsFont.pixelSize: 13
                gridVisible: true
                labelFormat: "%.1f"
            }

            // 1. 目标 35℃ 参考线 (蓝色虚线)
            LineSeries {
                id: targetLine
                name: "目标恒温线"
                color: "#3498DB"
                width: 2
                style: Qt.DashLine
                axisX: axisX
                axisY: axisY
            }

            // 2. 实际温度曲线 (明亮的橙红色，代表热量)
            LineSeries {
                id: tempSeries
                name: "实测温度"
                color: "#E67E22"
                width: 4
                axisX: axisX
                axisY: axisY
                pointsVisible: true
            }
        }
    }

    // ==========================================
    // 核心绘制逻辑
    // ==========================================
    // 依据温度序列更新实测曲线和目标温度参考线。
    function updateChartData() {
        if (!tempDataList || tempDataList.length === 0) return;

        tempSeries.clear();
        targetLine.clear();

        var totalPoints = tempDataList.length;

        // 遍历数组绘制实测线
        for (var i = 0; i < totalPoints; i++) {
            var val = tempDataList[i];
            tempSeries.append(i + 1, val);
        }

        // 绘制目标 35℃ 的参考线
        targetLine.append(1, root.targetTemp);
        targetLine.append(totalPoints, root.targetTemp);

        // 设置轴上限
        axisX.max = totalPoints;

        // 🌟 智能缩放 Y 轴补丁：如果温度真的跌破了 20℃，自动下调下限防止看不见
        var minVal = 20.0;
        for (var j = 0; j < totalPoints; j++) {
            if (tempDataList[j] < minVal) minVal = Math.floor(tempDataList[j] - 2);
        }
        axisY.min = minVal;
    }

    // 组件首次完成时先绘制默认温度曲线。
    Component.onCompleted: updateChartData()
}
