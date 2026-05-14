import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtCharts 2.3
import QtQml 2.12

Rectangle {
    id: root

    property real codLimit: 100.0
    property string currentTimeRange: "24h"
    property var codDataList: [48.3, 47.6, 46.8, 45.9, 45.1, 44.6, 44.0, 43.5, 43.0, 42.7, 42.4, 41.2]

    property bool tooltipVisible: false
    property string tooltipText: ""
    property point tooltipPosition: Qt.point(0, 0)

    signal requestDataUpdate(string range)

    onCodDataListChanged: updateChartData()
    onCurrentTimeRangeChanged: hidePointTooltip()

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

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                spacing: 5

                Text {
                    text: "最终出水 COD 历史趋势"
                    font.pixelSize: 20
                    font.bold: true
                    color: "#2C3E50"
                    font.family: "Microsoft YaHei"
                }

                Text {
                    text: "环保合规核心指标 (限值 " + root.codLimit + " mg/L)"
                    font.pixelSize: 14
                    color: "#7F8C8D"
                    font.family: "Microsoft YaHei"
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Row {
                spacing: 0

                Repeater {
                    model: ["24h", "7d"]

                    Button {
                        width: 80
                        height: 36
                        text: modelData === "24h" ? "24小时" : "7天"

                        background: Rectangle {
                            color: root.currentTimeRange === modelData ? "#3498DB" : "#F8F9FA"
                            border.color: "#DCDFE6"
                        }

                        contentItem: Text {
                            text: parent.text
                            color: root.currentTimeRange === modelData ? "white" : "#606266"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 14
                            font.bold: root.currentTimeRange === modelData
                            font.family: "Microsoft YaHei"
                        }

                        onClicked: {
                            if (root.currentTimeRange !== modelData) {
                                root.currentTimeRange = modelData
                                root.requestDataUpdate(modelData)
                            }
                        }
                    }
                }
            }
        }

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

            DateTimeAxis {
                id: axisX
                format: root.currentTimeRange === "24h" ? "hh:mm" : "MM-dd"
                tickCount: 6
                labelsColor: "#555555"
                labelsFont.pixelSize: 13
            }

            ValueAxis {
                id: axisY
                min: 0
                max: root.codLimit * 1.5
                titleText: "浓度 (mg/L)"
                titleFont.pixelSize: 13
                labelsColor: "#555555"
                labelsFont.pixelSize: 13
                gridVisible: true
            }

            LineSeries {
                id: limitLine
                name: "排放标准线"
                color: "#E74C3C"
                width: 2
                style: Qt.DashLine
                axisX: axisX
                axisY: axisY
            }

            SplineSeries {
                id: codSeries
                name: "实测 COD 浓度"
                color: "#3498DB"
                width: 3
                axisX: axisX
                axisY: axisY
                pointsVisible: true
                pointLabelsVisible: false

                onHovered: function(point, state) {
                    if (state) {
                        root.showPointTooltip(point)
                    } else {
                        root.hidePointTooltip()
                    }
                }
            }

            Rectangle {
                id: pointTooltip
                visible: root.tooltipVisible
                z: 10
                radius: 6
                color: "#FDFEFE"
                border.color: "#3498DB"
                border.width: 1
                opacity: 0.96
                width: tooltipLabel.implicitWidth + 20
                height: tooltipLabel.implicitHeight + 14
                x: chartView.plotArea.x + Math.max(0, Math.min(root.tooltipPosition.x, chartView.plotArea.width - width))
                y: chartView.plotArea.y + Math.max(0, Math.min(root.tooltipPosition.y, chartView.plotArea.height - height))

                Text {
                    id: tooltipLabel
                    anchors.centerIn: parent
                    text: root.tooltipText
                    color: "#2C3E50"
                    font.pixelSize: 12
                    font.family: "Microsoft YaHei"
                }
            }
        }
    }

    function updateChartData() {
        hidePointTooltip()

        if (!codDataList || codDataList.length === 0) {
            codSeries.clear()
            limitLine.clear()
            return
        }

        codSeries.clear()
        limitLine.clear()

        var now = new Date()
        var startTime
        if (root.currentTimeRange === "24h") {
            startTime = new Date(now.getTime() - 24 * 3600 * 1000)
        } else {
            startTime = new Date(now.getTime() - 7 * 24 * 3600 * 1000)
        }

        axisX.min = startTime
        axisX.max = now

        limitLine.append(startTime.getTime(), root.codLimit)
        limitLine.append(now.getTime(), root.codLimit)

        var totalPoints = codDataList.length
        var timeSpan = now.getTime() - startTime.getTime()
        var timeStep = totalPoints > 1 ? timeSpan / (totalPoints - 1) : 0
        var maxYValue = root.codLimit

        for (var i = 0; i < totalPoints; i++) {
            var pointTime = startTime.getTime() + (i * timeStep)
            var val = codDataList[i]
            codSeries.append(pointTime, val)

            if (val > maxYValue) {
                maxYValue = val
            }
        }

        axisY.max = Math.max(root.codLimit * 1.5, maxYValue * 1.2)
    }

    function showPointTooltip(point) {
        root.tooltipText = formatTooltipText(point)

        var pointPosition = chartView.mapToPosition(point, codSeries)
        var tooltipWidth = tooltipLabel.implicitWidth + 20
        var tooltipHeight = tooltipLabel.implicitHeight + 14
        var tooltipX = pointPosition.x - tooltipWidth / 2
        var tooltipY = pointPosition.y - tooltipHeight - 12

        if (tooltipY < 0) {
            tooltipY = pointPosition.y + 12
        }

        root.tooltipPosition = Qt.point(tooltipX, tooltipY)
        root.tooltipVisible = true
    }

    function hidePointTooltip() {
        root.tooltipVisible = false
    }

    function formatTooltipText(point) {
        var pointDate = new Date(point.x)
        var timeText = Qt.formatDateTime(pointDate, "MM-dd hh:mm")
        return "时间: " + timeText + "\nCOD: " + Number(point.y).toFixed(1) + " mg/L"
    }

    Component.onCompleted: updateChartData()
}
