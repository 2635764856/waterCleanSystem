import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "../HistoryDataChart"
Rectangle {
    id: historyRoot
    readonly property bool hasHistoryDataService: typeof historyDataService !== "undefined" && historyDataService !== null
    readonly property bool hasTrashProcessBackend: typeof trashProcessBackend !== "undefined" && trashProcessBackend !== null
    readonly property var processSnapshot: hasTrashProcessBackend ? trashProcessBackend.snapshot : ({})

    // 从后台实时快照中读取列表型回退数据。
    function snapshotList(key, fallbackValue) {
        var value = processSnapshot[key]
        return value === undefined || value === null ? fallbackValue : value
    }

    // 历史页优先使用数据库序列，没有时回退到后台内存中的演示序列。
    function preferredList(dbValue, snapshotKey, fallbackValue) {
        if (dbValue !== undefined && dbValue !== null && dbValue.length !== undefined && dbValue.length > 0) {
            return dbValue
        }

        if (hasTrashProcessBackend) {
            return snapshotList(snapshotKey, fallbackValue)
        }

        return fallbackValue
    }

    // 🌟 核心：确保根节点能获取父级（StackView）的尺寸
    anchors.fill: parent
    color: "#F0F2F5" // 页面底色

    ColumnLayout {
        // 🌟 核心：布局管理器必须填满父节点，否则子项会塌陷到 (0,0)
        anchors.fill: parent
        anchors.margins: 15
        spacing: 15

        // ==========================================
        // 上半部分：2 个大图表区域 (RowLayout)
        // ==========================================
        RowLayout {
            id: topRow
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 1 // 设置权重，上下比例 1:1
            spacing: 15

            CodChart{
                id:codChart1
                Layout.fillHeight:  true
                Layout.fillWidth:  true
                currentTimeRange: hasHistoryDataService ? historyDataService.currentCodRange : "24h"
                codDataList: historyRoot.preferredList(
                                 hasHistoryDataService ? historyDataService.codData : [],
                                 historyRoot.hasTrashProcessBackend && (!hasHistoryDataService || historyDataService.currentCodRange === "24h")
                                     ? "historyCod24h"
                                     : "historyCod7d",
                                 hasHistoryDataService && historyDataService.currentCodRange === "7d"
                                     ? [51.5, 50.8, 49.9, 49.1, 48.4, 47.8, 47.1, 46.5, 45.9, 45.3, 44.8, 44.2, 43.7, 43.2]
                                     : [48.3, 47.6, 46.8, 45.9, 45.1, 44.6, 44.0, 43.5, 43.0, 42.7, 42.4, 41.2])
                // COD 图切换时间范围时，回调后台重新拉取对应窗口的数据。
                onRequestDataUpdate: {
                    if (hasHistoryDataService) {
                        historyDataService.refresh(range)
                    }
                }
            }

            WaterInOutData{
                id:waterInOutData1
                Layout.fillHeight: true
                Layout.fillWidth: true
                dailyInflowData: historyRoot.preferredList(
                                     hasHistoryDataService ? historyDataService.dailyInflow : [],
                                     "historyDailyInflow",
                                     [2830, 2865, 2890, 2920, 2955, 2980, 3012])
                dailyOutflowData: historyRoot.preferredList(
                                      hasHistoryDataService ? historyDataService.dailyOutflow : [],
                                      "historyDailyOutflow",
                                      [725, 752, 779, 801, 820, 836, 845])
            }
        }

        // ==========================================
        // 下半部分：3 个大图表区域 (RowLayout)
        // ==========================================
        RowLayout {
            id: bottomRow
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 1 // 设置权重，上下比例 1:1
            spacing: 15

            TmpChart{
                id:tmpChart1
                Layout.fillHeight: true
                Layout.fillWidth: true
                tmpDataList: historyRoot.preferredList(
                                 hasHistoryDataService ? historyDataService.tmp : [],
                                 "historyTmp",
                                 [0.019, 0.020, 0.021, 0.022, 0.023, 0.024, 0.025, 0.026,
                                  0.027, 0.028, 0.029, 0.0295, 0.0300, 0.0290])
            }

            DoChart{
                id:doChart1
                Layout.fillHeight: true
                Layout.fillWidth: true
                doDataList: historyRoot.preferredList(
                                hasHistoryDataService ? historyDataService.doData : [],
                                "historyDo",
                                [1.9, 2.0, 2.1, 2.3, 2.5, 2.6, 2.4, 2.2, 2.1, 2.3, 2.5, 2.4, 2.2, 2.3])
            }

            TempChart{
                id:tempChart1
                Layout.fillHeight: true
                Layout.fillWidth: true
                tempDataList: historyRoot.preferredList(
                                  hasHistoryDataService ? historyDataService.temp : [],
                                  "historyTemp",
                                  [34.2, 34.4, 34.7, 34.9, 35.0, 35.2, 35.3, 34.9, 34.7, 34.8, 35.0, 35.1, 35.2, 35.1])
            }
        }
    }

    // 页面首次进入时默认先加载 24 小时历史趋势。
    Component.onCompleted: {
        if (hasHistoryDataService) {
            historyDataService.refresh("24h")
        }
    }
}
