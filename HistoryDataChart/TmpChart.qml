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
    property real cipWarningLimit: 0.050   // 黄线: 在线化学清洗(CIP)预警值 (MPa)
    property real stopDangerLimit: 0.070   // 红线: 停机彻底清洗极限值 (MPa)

    // 接口：接收 14 个点的数据
    property var tmpDataList: [0.015, 0.016, 0.016, 0.018, 0.020, 0.022, 0.023, 0.026, 0.029, 0.031, 0.034, 0.036, 0.039, 0.042]

    // TMP 数据变化后立即刷新图表。
    onTmpDataListChanged: updateChartData()

    Layout.fillWidth: true
    Layout.fillHeight: true
    color: "#FFFFFF"
    radius: 8
    border.color: "#D0D7DE"
    border.width: 1
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15 // 放大边距让呼吸感更强
        spacing: 10

        // --- 头部标题区 (居中设计) ---
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter // 🌟 整个标题组居中
            spacing: 5

            Text {
                text: "MBR 跨膜压差 (TMP) 趋势"
                font.pixelSize: 20 // 🌟 放大主标题
                font.bold: true; color: "#2C3E50"
                font.family: "Microsoft YaHei"
                Layout.alignment: Qt.AlignHCenter // 🌟 文字居中
            }
            Text {
                text: "压力上升代表膜堵塞 | 黄线: CIP | 红线: 停机"
                font.pixelSize: 14 // 🌟 放大副标题
                color: "#7F8C8D"; font.family: "Microsoft YaHei"
                Layout.alignment: Qt.AlignHCenter // 🌟 文字居中
            }
        }

        // --- 折线图展示区 ---
        ChartView {
            id: chartView
            Layout.fillWidth: true
            Layout.fillHeight: true
            antialiasing: true
            backgroundColor: "transparent"

            legend.visible: false

            // X 轴：用连续数值轴表示天数
            // X 轴：用连续数值轴表示天数
            ValueAxis {
                  id: axisX
                  min: 1
                  max: 14

                            // 🌟 修复 1：将中文移动到不会乱码的轴标题上
                  titleText: "时间 (h)"
                  titleFont.pixelSize: 13

                  tickCount: 7 // 显示 7 个刻度点，避免太挤

                            // 🌟 修复 2：去掉中文字符，强制显示为没有小数的整数
                  labelFormat: "%.0f"

                  labelsColor: "#555555"
                  labelsFont.pixelSize: 13
                  }

            // Y 轴：压力数值
            ValueAxis {
                id: axisY
                min: 0
                max: 0.06
                titleText: "TMP (MPa)"
                titleFont.pixelSize: 13 // 🌟 放大 Y 轴标题
                labelsColor: "#555555"
                labelsFont.pixelSize: 13 // 🌟 放大 Y 轴数字
                gridVisible: true
                labelFormat: "%.3f"
            }

            // 1. 黄线：CIP 预警线
            LineSeries {
                id: warningLine
                name: "CIP 预警"
                color: "#F39C12"
                width: 2
                style: Qt.DashLine
                axisX: axisX
                axisY: axisY
            }

            // 2. 红线：停机清洗线
            LineSeries {
                id: dangerLine
                name: "停机清洗极限"
                color: "#E74C3C"
                width: 2
                style: Qt.DashLine
                axisX: axisX
                axisY: axisY
            }

            // 3. 实际压差趋势线
            LineSeries {
                id: tmpSeries
                name: "TMP 实测值"
                color: "#8E44AD"
                width: 4 // 🌟 线条加粗，使其在小图表中更显眼
                axisX: axisX
                axisY: axisY
                pointsVisible: true
                pointLabelsFormat: "@yPoint"
            }
        }
    }

    // ==========================================
    // 核心绘制逻辑
    // ==========================================
    // 依据 TMP 序列重建告警线和实测曲线。
    function updateChartData() {
        if (!tmpDataList || tmpDataList.length === 0) return;

        tmpSeries.clear();
        warningLine.clear();
        dangerLine.clear();

        var totalPoints = tmpDataList.length;
        var maxYValue = root.stopDangerLimit;

        // 遍历数组，X轴坐标从 1 开始（第1天到第14天）
        for (var i = 0; i < totalPoints; i++) {
            var val = Math.abs(tmpDataList[i]);
            tmpSeries.append(i + 1, val);

            if (val > maxYValue) maxYValue = val;
        }

        // 画黄线和红线 (贯穿 1 到 totalPoints)
        warningLine.append(1, root.cipWarningLimit);
        warningLine.append(totalPoints, root.cipWarningLimit);

        dangerLine.append(1, root.stopDangerLimit);
        dangerLine.append(totalPoints, root.stopDangerLimit);

        // 设置轴上限
        axisY.max = maxYValue * 1.2;
        axisX.max = totalPoints;
    }

    // 组件首次完成时先绘制默认 TMP 曲线。
    Component.onCompleted: updateChartData()
}
