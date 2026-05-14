#ifndef OPERATIONLOGSERVICE_H
#define OPERATIONLOGSERVICE_H

#include <QAbstractListModel>
#include <QString>
#include <QUrl>
#include <QVector>

class QTimer;

// 提供操作日志的内存模型、落盘缓存与 QML 访问能力。
class OperationLogService : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(QString savePath READ savePath NOTIFY savePathUrlChanged)
    Q_PROPERTY(QUrl savePathUrl READ savePathUrl NOTIFY savePathUrlChanged)

public:
    enum LogRoles {
        LogIdRole = Qt::UserRole + 1,
        ContentRole,
        OperatorUserIdRole,
        TimeRole
    };

    // 初始化日志模型与定时刷盘器。
    explicit OperationLogService(QObject *parent = nullptr);
    // 销毁前尽量把待写日志刷入磁盘。
    ~OperationLogService() override;

    // 返回当前日志条目数量。
    int count() const;
    // 返回列表模型的行数。
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    // 返回指定行指定角色的数据。
    QVariant data(const QModelIndex &index, int role) const override;
    // 声明 QML 可访问的角色名称。
    QHash<int, QByteArray> roleNames() const override;

    // 返回当前日志文件的本地路径。
    QString savePath() const;
    // 返回当前日志文件的 URL 形式路径。
    QUrl savePathUrl() const;
    // 设置日志文件保存路径，并尝试加载既有日志。
    void setSavePathUrl(const QUrl &savePathUrl);

    // 追加一条新的操作日志到内存缓冲区。
    Q_INVOKABLE void appendLog(const QString &content, const QString &operatorUserId);

public slots:
    // 将待写日志批量追加到磁盘文件中。
    void flushPendingLogs();

signals:
    // 通知界面日志数量已经变化。
    void countChanged();
    // 通知界面日志文件路径已经变化。
    void savePathUrlChanged();

private:
    struct OperationLogEntry {
        qint64 id = 0;
        QString content;
        QString operatorUserId;
        QString operationTime;
    };

    // 将用户选择的 URL 规整为可写入的本地文件路径。
    QString resolveLocalFilePath(const QUrl &url) const;
    // 兜底规范化操作人编号，避免出现空值。
    QString normalizedOperatorUserId(const QString &operatorUserId) const;
    // 将日志条目序列化为单行 JSON 文本。
    QByteArray serializeEntry(const OperationLogEntry &entry) const;
    // 从单行 JSON 文本中解析出日志条目。
    bool parseEntry(const QByteArray &line, OperationLogEntry *entry) const;
    // 从历史日志文件恢复已有数据到内存模型。
    void loadExistingLogs();

private:
    QVector<OperationLogEntry> m_entries;
    QVector<OperationLogEntry> m_pendingEntries;
    QUrl m_savePathUrl;
    qint64 m_nextId = 1;
    QTimer *m_flushTimer;
};

#endif // OPERATIONLOGSERVICE_H
