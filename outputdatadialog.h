#ifndef OUTPUTDATADIALOG_H
#define OUTPUTDATADIALOG_H

#include <QDialog>
#include <QHash>
#include <QVariantMap>

class TrashProcessBackend;
class QStandardItemModel;

namespace Ui {
class outputDataDialog;
}

// 数据导出对话框，负责预览、勾选并导出当前工艺快照字段。
class outputDataDialog : public QDialog
{
    Q_OBJECT

public:
    // 定义不同导出菜单对应的数据分组。
    enum ExportCategory {
        KeyDataExport,
        BiochemicalStageExport,
        NanoFiltrationExport
    };

    // 初始化导出预览表格并绑定后台快照源。
    explicit outputDataDialog(TrashProcessBackend *backend, QWidget *parent = nullptr);
    // 释放导出对话框界面资源。
    ~outputDataDialog();

    // 切换当前导出分类并刷新预览内容。
    void setExportCategory(ExportCategory category);

private slots:
    // 根据最新快照重建导出预览表格。
    void refreshPreview();
    // 将勾选字段导出到文本或 CSV 文件。
    void handleSaveClicked();

private:
    // 返回当前分类对应的导出标题。
    QString exportTitle() const;
    // 生成默认导出文件名。
    QString defaultFileName() const;
    // 从后台读取当前快照。
    QVariantMap currentSnapshot() const;
    // 按指定精度格式化数值。
    QString formatValue(double value, int decimals) const;
    // 将当前快照重新映射为可展示的表格模型。
    void rebuildModel(const QVariantMap &snapshot);
    // 刷新窗口标题和按钮文案。
    void updateWindowText();

    Ui::outputDataDialog *ui;
    TrashProcessBackend *m_backend;
    QStandardItemModel *m_model;
    QHash<QString, Qt::CheckState> m_checkStates;
    ExportCategory m_category = KeyDataExport;
    QString m_lastSavePath;
};

#endif // OUTPUTDATADIALOG_H
