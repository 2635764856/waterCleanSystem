import QtQuick 2.0
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtQml 2.12
import "../SelfDesignedParts"
Rectangle {
    id:dataChartPage
    width: parent.width
    height: parent.height
    readonly property bool hasDataChartService: typeof dataChartService !== "undefined" && dataChartService !== null
    readonly property bool hasTrashProcessBackend: typeof trashProcessBackend !== "undefined" && trashProcessBackend !== null
    readonly property var databaseSnapshot: hasDataChartService ? dataChartService.snapshot : ({})
    readonly property var processSnapshot: hasTrashProcessBackend ? trashProcessBackend.snapshot : ({})
    readonly property real chartDesignCapacityValue: snapshotNumber("chartDesignCapacity", 3200.0)
    readonly property real chartCurrentLoadRateValue: Math.min(
                                                          100.0,
                                                          Math.max(
                                                              snapshotNumber("overallInletFlow", 125.5),
                                                              snapshotNumber("facTotalFlowRate", 35.2))
                                                          * 24.0
                                                          / Math.max(chartDesignCapacityValue, 1.0)
                                                          * 100.0)
    readonly property var chartAlarmList: preferredAlarmList()
    readonly property var chartWaterParams: [
        {
            name: "COD",
            inVal: snapshotNumber("overallInletCOD", 2850.0),
            outVal: snapshotNumber("facOutflowCOD", 42.5),
            limit: 50.0,
            unit: "mg/L"
        },
        {
            name: "氨氮 (NH3-N)",
            inVal: snapshotNumber("overallInletNH3N", 820.0),
            outVal: snapshotNumber("facOutflowNH3N", 7.8),
            limit: 15.0,
            unit: "mg/L"
        },
        {
            name: "总氮 (TN)",
            inVal: snapshotNumber("overallInletTN", 950.0),
            outVal: snapshotNumber("overallOutletTN", 28.0),
            limit: 40.0,
            unit: "mg/L"
        },
        {
            name: "电导率",
            inVal: snapshotNumber("overallInletConductivity", 15000.0),
            outVal: snapshotNumber("overallOutletConductivity", 450.0),
            limit: 3000.0,
            unit: "μS/cm"
        }
    ]
    readonly property var chartChemicals: [
        {
            name: "PAC (聚合氯化铝)",
            val: snapshotNumber("chartPacUsage", 320.5),
            max: 500.0,
            unit: "kg",
            color: "#00E5FF"
        },
        {
            name: "PAM (聚丙烯酰胺)",
            val: snapshotNumber("chartPamUsage", 45.2),
            max: 100.0,
            unit: "kg",
            color: "#B388FF"
        },
        {
            name: "复合碳源",
            val: snapshotNumber("chartCarbonUsage", 850.0),
            max: 1000.0,
            unit: "L",
            color: "#00FF9D"
        }
    ]

    // 优先读取数据库快照，缺失时再回退到工艺实时快照。
    function resolvedValue(key) {
        var value = databaseSnapshot[key]
        if (value !== undefined && value !== null) {
            return value
        }
        return processSnapshot[key]
    }

    // 把指定键解析成数字；解析失败时返回兜底值。
    function snapshotNumber(key, fallbackValue) {
        var value = resolvedValue(key)
        var parsedValue = Number(value)
        return value === undefined || value === null || isNaN(parsedValue) ? fallbackValue : parsedValue
    }

    // 读取列表型数据，缺失时返回兜底列表。
    function snapshotList(key, fallbackValue) {
        var value = resolvedValue(key)
        return value === undefined || value === null ? fallbackValue : value
    }

    // 告警摘要优先使用数据库侧结果，没有时回退到后台内存快照。
    function preferredAlarmList() {
        var databaseValue = databaseSnapshot["chartAlarmList"]
        if (databaseValue !== undefined && databaseValue !== null && databaseValue.length > 0) {
            return databaseValue
        }

        var snapshotValue = processSnapshot["chartAlarmList"]
        return snapshotValue === undefined || snapshotValue === null ? [] : snapshotValue
    }

    // 统一格式化看板上的数值展示精度。
    function formatNumber(value, decimals) {
        var parsedValue = Number(value)
        return isNaN(parsedValue) ? Number(0).toFixed(decimals) : parsedValue.toFixed(decimals)
    }

    // 页面首次加载时主动触发一次图表数据刷新。
    Component.onCompleted: {
        if (hasDataChartService) {
            dataChartService.refresh()
        }
    }

    Timer {
        interval: 5000
        running: dataChartPage.visible && dataChartPage.hasDataChartService
        repeat: true
        onTriggered: dataChartService.refresh()
    }

    ColumnLayout {
           anchors.fill: parent
           anchors.margins: 20
           spacing: 10
            AlarmBanner{
                id:alarmBanner1
                Layout.fillWidth: true
                Layout.fillHeight: true
                alarmList: dataChartPage.chartAlarmList
            }
           // 引入我们刚才写的KPI头部组件
           WaterKpiCard {
               id: kpiHeader
               Layout.fillWidth: true // 关键：让它自适应外部宽度
               Layout.fillHeight: true
               dailyInflow: dataChartPage.formatNumber(dataChartPage.snapshotNumber("chartDailyInflow", 1250.5), 1)
               totalProcessed: dataChartPage.formatNumber(
                                   dataChartPage.snapshotNumber("chartProcessedBaseWanTon", 84.0)
                                   + dataChartPage.snapshotNumber("facTotalFlowAcc", 12540.0) / 10000.0,
                                   5)
               designCapacity: dataChartPage.chartDesignCapacityValue
               currentLoadRate: dataChartPage.chartCurrentLoadRateValue
           }
           ComplianceBorad{
               id:complianceBorad1
               Layout.fillWidth: true
               Layout.fillHeight: true
               waterParams: dataChartPage.chartWaterParams
           }
           ComsumptionBorad{
            id:comsumptionBorad1
            Layout.fillWidth: true
            Layout.fillHeight: true
            powerUsage: dataChartPage.snapshotNumber("chartPowerUsage", 12540.5)
            powerPrice: dataChartPage.snapshotNumber("chartPowerPrice", 0.65)
            chemicals: dataChartPage.chartChemicals
           }
           EquipmentBorad{
                id:equipmentBorad1
                Layout.fillWidth: true
                Layout.fillHeight: true
           }
//           Item {
//               Layout.fillHeight: true
//               Layout.fillHeight: true
//           }

     }

}
