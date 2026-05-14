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
    property real doTargetMin: 3.2 // 理想区间下限 (mg/L)
    property real doTargetMax: 4.3 // 理想区间上限 (mg/L)

    // 接口：接收 14 个点的数据 (模拟过去14小时的 DO 震荡趋势)
    property var doDataList: [1.5, 2.1, 2.5, 3.8, 3.1, 2.6, 2.2, 1.8, 2.1, 2.8, 3.5, 2.9, 2.5, 2.2]

    // DO 数据更新后立即重绘曲线。
    onDoDataListChanged: updateChartData()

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
                text: "好氧池 DO (溶解氧) 波动趋势"
                font.pixelSize: 20
                font.bold: true; color: "#2C3E50"
                font.family: "Microsoft YaHei"
                Layout.alignment: Qt.AlignHCenter
            }
            Text {
                text: "能耗与脱氮的平衡点 | 绿色虚线带: 最佳节能控制区 (3.0~4.0)"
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

            // Y 轴：DO 浓度
            ValueAxis {
                id: axisY
                min: 0
                max: 5.0 // 默认上限，通常 DO 很少超过 5
                titleText: "DO (mg/L)"
                titleFont.pixelSize: 13
                labelsColor: "#555555"
                labelsFont.pixelSize: 13
                gridVisible: true
                labelFormat: "%.1f"
            }

            // --- 区域 1：目标上限线 (不可见，仅用于辅助) ---
            LineSeries {
                id: targetMaxLine
                color: "#27AE60" // 绿色
                width: 2
                style: Qt.DashLine
                axisX: axisX
                axisY: axisY
            }

            // --- 区域 2：目标下限线 (不可见，仅用于辅助) ---
            LineSeries {
                id: targetMinLine
                color: "#27AE60" // 绿色
                width: 2
                style: Qt.DashLine
                axisX: axisX
                axisY: axisY
            }

            // --- 区域 3：底线 (X轴基准线，用于填充阴影) ---
            LineSeries {
                id: baseLine
                color: "transparent"
                axisX: axisX
                axisY: axisY
            }

            // --- 区域 4：实际 DO 曲线 ---
            LineSeries {
                id: doSeries
                color: "#2980B9" // 深水蓝色边界
                width: 3
                axisX: axisX
                axisY: axisY
            }

            // --- 区域 5：水体浅蓝色填充面积 ---
            AreaSeries {
                id: areaSeries
                name: "水体含氧量"
                color: Qt.rgba(52/255, 152/255, 219/255, 0.4) // 半透明的浅蓝色
                borderColor: "transparent" // 边框用上面 doSeries 画了，这里透明
                axisX: axisX
                axisY: axisY

                // 设置上限为 DO 数据线，下限为 0 基准线
                upperSeries: doSeries
                lowerSeries: baseLine
            }
        }
    }

    // ==========================================
    // 核心绘制逻辑
    // ==========================================
    // 重建 DO 曲线、目标区间线和面积填充。
    function updateChartData() {
        if (!doDataList || doDataList.length === 0) return;

        doSeries.clear();
        baseLine.clear();
        targetMaxLine.clear();
        targetMinLine.clear();

        var totalPoints = doDataList.length;
        var maxYValue = root.doTargetMax;

        // 遍历数组，画出真实数据和 0 基准线
        for (var i = 0; i < totalPoints; i++) {
            var val = doDataList[i];
            doSeries.append(i + 1, val);
            baseLine.append(i + 1, 0.0); // 基准线永远贴在 Y=0

            if (val > maxYValue) maxYValue = val;
        }

        // 画绿色的目标区间上下限
        targetMaxLine.append(1, root.doTargetMax);
        targetMaxLine.append(totalPoints, root.doTargetMax);

        targetMinLine.append(1, root.doTargetMin);
        targetMinLine.append(totalPoints, root.doTargetMin);

        // 设置轴上限 (给最高点留出 15% 的头顶空间)
        axisY.max = maxYValue * 1.15;
        axisX.max = totalPoints;
    }

    // 组件首次完成时先画出默认曲线。
    Component.onCompleted: updateChartData()
}
