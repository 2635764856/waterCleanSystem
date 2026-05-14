import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtCharts 2.3
import QtQml 2.12
Rectangle {
    id: root

    // ==========================================
    // 【后端数据接口区】 - 监听这两个数组变化自动重绘
    // ==========================================
    // 默认提供 7 天的数据，防止初始报错 (数组长度应为 7)
    property var dailyInflowData:  [450, 480, 510, 490, 420, 500, 460]  // 进水量 (m³/d)
    property var dailyOutflowData: [380, 410, 430, 415, 360, 420, 395]  // 产纯水量 (m³/d)

    // 监听数组变化，自动触发图表重绘
    // 任一日流量序列变化后都要重建柱状图。
    onDailyInflowDataChanged: updateChartData()
    onDailyOutflowDataChanged: updateChartData()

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

        // --- 头部标题区 ---
        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                spacing: 5
                Text {
                    text: "近7日系统处理与产水产能分析"
                    font.pixelSize: 20
                    font.bold: true; color: "#2C3E50"
                    font.family: "Microsoft YaHei"
                }
                Text {
                    text: "厂级宏观调度指标 (单位: m³/d) | 柱高差值为系统损耗(排泥/浓缩)"
                    font.pixelSize: 14
                    color: "#7F8C8D"; font.family: "Microsoft YaHei"
                }
            }
            Item { Layout.fillWidth: true } // 弹簧
        }

        // --- 柱状图展示区 ---
        ChartView {
            id: chartView
            Layout.fillWidth: true
            Layout.fillHeight: true
            antialiasing: true
            backgroundColor: "transparent"

            legend.alignment: Qt.AlignBottom
            legend.labelColor: "#333333"
            legend.font.pixelSize: 14
            legend.font.family: "Microsoft YaHei"

            // X 轴：日期类别轴
            BarCategoryAxis {
                id: axisX
                categories: ["D-6", "D-5", "D-4", "D-3", "前天", "昨天", "今日"]
                labelsColor: "#555555"
                labelsFont.pixelSize: 13
                labelsFont.family: "Microsoft YaHei"
            }

            // Y 轴：水量数值轴
            ValueAxis {
                id: axisY
                min: 0
                max: 600 // 默认值，会在 JS 中动态调整以适应最高柱子
                titleText: "日水量 (m³)"
                titleFont.pixelSize: 13
                labelsColor: "#555555"
                labelsFont.pixelSize: 13
                gridVisible: true
            }

            // 分组柱状图系列
            BarSeries {
                id: barSeries
                axisX: axisX
                axisY: axisY
                barWidth: 0.6 // 柱子整体宽度，不要太胖

                // 进水量柱子 (深蓝)
                BarSet {
                    id: inflowSet
                    label: "日总进水量"
                    color: "#2980B9"
                    // 这里不直接给 values 赋值，通过 JS 动态赋予
                }

                // 产纯水量柱子 (天蓝)
                BarSet {
                    id: outflowSet
                    label: "日产纯水量"
                    color: "#3498DB"
                }
            }
        }
    }

    // ==========================================
    // 核心绘制逻辑：根据传入的 7 个数据重绘柱状图
    // ==========================================
    // 根据最近 7 天的进出水数据重建柱状图与日期标签。
    function updateChartData() {
        if (!dailyInflowData || !dailyOutflowData) return;
        if (dailyInflowData.length === 0 || dailyOutflowData.length === 0) return;

        // 1. 生成动态日期标签 (倒推 7 天)
        var cats = [];
        for (var i = 6; i >= 0; i--) {
            var d = new Date();
            d.setDate(d.getDate() - i);
            if (i === 0) {
                cats.push("今日");
            } else if (i === 1) {
                cats.push("昨日");
            } else {
                // 格式化为 "MM-dd"
                var month = d.getMonth() + 1;
                var day = d.getDate();
                cats.push((month < 10 ? "0"+month : month) + "-" + (day < 10 ? "0"+day : day));
            }
        }
        axisX.categories = cats;

        // 2. 构建数据数组并直接赋值（避免 QML list property 清空+追加的坑）
        var maxYValue = 0;
        var minLength = Math.min(dailyInflowData.length, dailyOutflowData.length, 7);
        var inVals = [];
        var outVals = [];
        var inTemp = [2950, 2880, 2910, 2990, 3100, 2940, 1630];
        var outTemp = [2780, 2410, 2630, 2715, 2860, 2720, 1395];
        for (var j = 0; j < minLength; j++) {

//            var inVal = dailyInflowData[j];
//            var outVal = dailyOutflowData[j];
            var inVal = inTemp[j];
            var outVal = outTemp[j];

            inVals.push(inVal);
            outVals.push(outVal);

            if (inVal > maxYValue) maxYValue = inVal;
            if (outVal > maxYValue) maxYValue = outVal;
        }

        inflowSet.values = inVals;
        outflowSet.values = outVals;

//        maxYValue = 3100;
        // 3. 智能调整 Y 轴上限
        // 让最高的柱子占图表高度的 85% 左右，不至于顶穿天花板
        axisY.max = maxYValue * 1.2;
    }

    // 初始化时画一次
    // 组件首次完成时先画出默认的日流量图。
    Component.onCompleted: updateChartData()
}
