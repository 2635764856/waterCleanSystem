#include "operationlogservice.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QTimer>

namespace {
// 控制日志缓冲刷盘频率，避免每次点击都直接落盘。
const int kFlushIntervalMs = 2 * 60 * 1000;
const char kDefaultLogFileName[] = "operation_logs.log";
}

// 初始化日志模型并开启定时刷盘机制。
OperationLogService::OperationLogService(QObject *parent)
    : QAbstractListModel(parent)
    , m_flushTimer(new QTimer(this))
{
    m_flushTimer->setInterval(kFlushIntervalMs);
    connect(m_flushTimer, &QTimer::timeout, this, &OperationLogService::flushPendingLogs);
    m_flushTimer->start();
}

// 析构前强制刷盘，尽量避免日志停留在内存缓冲区。
OperationLogService::~OperationLogService()
{
    flushPendingLogs();
}

// 返回当前内存模型中的日志数量，供 QML 直接绑定。
int OperationLogService::count() const
{
    return m_entries.size();
}

// 仅根节点可展示，子项一律返回 0 行。
int OperationLogService::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }

    return m_entries.size();
}

// 根据角色名向 QML 暴露日志字段内容。
QVariant OperationLogService::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_entries.size()) {
        return QVariant();
    }

    const OperationLogEntry &entry = m_entries.at(index.row());
    switch (role) {
    case LogIdRole:
        return QString::number(entry.id);
    case ContentRole:
        return entry.content;
    case OperatorUserIdRole:
        return entry.operatorUserId;
    case TimeRole:
        return entry.operationTime;
    default:
        return QVariant();
    }
}

// 声明模型角色，便于 QML 中按字段名访问。
QHash<int, QByteArray> OperationLogService::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles.insert(LogIdRole, "logId");
    roles.insert(ContentRole, "content");
    roles.insert(OperatorUserIdRole, "operatorUserId");
    roles.insert(TimeRole, "time");
    return roles;
}

// 返回当前日志输出路径的本地文件形式。
QString OperationLogService::savePath() const
{
    return resolveLocalFilePath(m_savePathUrl);
}

// 返回日志输出路径的 URL 形式。
QUrl OperationLogService::savePathUrl() const
{
    return m_savePathUrl;
}

// 切换日志文件时先刷掉旧缓冲，再尝试恢复历史内容。
void OperationLogService::setSavePathUrl(const QUrl &savePathUrl)
{
    const QString localPath = resolveLocalFilePath(savePathUrl);
    if (localPath.isEmpty()) {
        return;
    }

    const QUrl normalizedUrl = QUrl::fromLocalFile(localPath);
    if (normalizedUrl == m_savePathUrl) {
        return;
    }

    flushPendingLogs();

    m_savePathUrl = normalizedUrl;
    emit savePathUrlChanged();

    if (m_entries.isEmpty()) {
        loadExistingLogs();
    }
}

// 新日志先写入内存模型，再进入待刷盘队列。
void OperationLogService::appendLog(const QString &content, const QString &operatorUserId)
{
    const QString trimmedContent = content.trimmed();
    if (trimmedContent.isEmpty()) {
        return;
    }

    OperationLogEntry entry;
    entry.id = m_nextId++;
    entry.content = trimmedContent;
    entry.operatorUserId = normalizedOperatorUserId(operatorUserId);
    entry.operationTime = QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"));

    beginInsertRows(QModelIndex(), 0, 0);
    m_entries.prepend(entry);
    endInsertRows();
    emit countChanged();

    m_pendingEntries.append(entry);
}

// 批量追加写盘，兼顾界面响应与日志持久化可靠性。
void OperationLogService::flushPendingLogs()
{
    if (m_pendingEntries.isEmpty()) {
        return;
    }

    const QString localPath = resolveLocalFilePath(m_savePathUrl);
    if (localPath.isEmpty()) {
        return;
    }

    QFileInfo fileInfo(localPath);
    QDir parentDir = fileInfo.dir();
    if (!parentDir.exists() && !parentDir.mkpath(QStringLiteral("."))) {
        return;
    }

    QFile file(localPath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text)) {
        return;
    }

    for (const OperationLogEntry &entry : qAsConst(m_pendingEntries)) {
        file.write(serializeEntry(entry));
        file.write("\n");
    }

    file.close();
    m_pendingEntries.clear();
}

// 把用户传入的目录、文件或 URL 统一折叠为最终文件路径。
QString OperationLogService::resolveLocalFilePath(const QUrl &url) const
{
    QString localPath = url.isLocalFile() ? url.toLocalFile() : url.toString();
    localPath = QDir::cleanPath(localPath);
    if (localPath.isEmpty()) {
        return QString();
    }

    QFileInfo fileInfo(localPath);
    if ((fileInfo.exists() && fileInfo.isDir())
            || localPath.endsWith(QLatin1Char('/'))
            || localPath.endsWith(QLatin1Char('\\'))) {
        return QDir(localPath).filePath(QString::fromLatin1(kDefaultLogFileName));
    }

    return localPath;
}

// 操作人为空时给出统一兜底值，避免日志字段缺失。
QString OperationLogService::normalizedOperatorUserId(const QString &operatorUserId) const
{
    const QString trimmedUserId = operatorUserId.trimmed();
    return trimmedUserId.isEmpty() ? QStringLiteral("unknown") : trimmedUserId;
}

// 每行使用紧凑 JSON，便于后续恢复与外部处理。
QByteArray OperationLogService::serializeEntry(const OperationLogEntry &entry) const
{
    QJsonObject object;
    object.insert(QStringLiteral("id"), QString::number(entry.id));
    object.insert(QStringLiteral("content"), entry.content);
    object.insert(QStringLiteral("operatorUserId"), entry.operatorUserId);
    object.insert(QStringLiteral("time"), entry.operationTime);
    return QJsonDocument(object).toJson(QJsonDocument::Compact);
}

// 从单行 JSON 中恢复一条操作日志。
bool OperationLogService::parseEntry(const QByteArray &line, OperationLogEntry *entry) const
{
    if (entry == nullptr) {
        return false;
    }

    QJsonParseError parseError;
    const QJsonDocument document = QJsonDocument::fromJson(line, &parseError);
    if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
        return false;
    }

    const QJsonObject object = document.object();
    bool idOk = false;
    const qint64 id = object.value(QStringLiteral("id")).toString().toLongLong(&idOk);
    if (!idOk) {
        return false;
    }

    entry->id = id;
    entry->content = object.value(QStringLiteral("content")).toString();
    entry->operatorUserId = object.value(QStringLiteral("operatorUserId")).toString();
    entry->operationTime = object.value(QStringLiteral("time")).toString();
    return !entry->content.isEmpty() && !entry->operationTime.isEmpty();
}

// 首次指定日志文件后，把历史内容恢复进模型并续接编号。
void OperationLogService::loadExistingLogs()
{
    const QString localPath = resolveLocalFilePath(m_savePathUrl);
    if (localPath.isEmpty()) {
        return;
    }

    QVector<OperationLogEntry> loadedEntries;
    qint64 maxId = 0;

    QFile file(localPath);
    if (file.exists() && file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        while (!file.atEnd()) {
            const QByteArray line = file.readLine().trimmed();
            if (line.isEmpty()) {
                continue;
            }

            OperationLogEntry entry;
            if (!parseEntry(line, &entry)) {
                continue;
            }

            loadedEntries.append(entry);
            if (entry.id > maxId) {
                maxId = entry.id;
            }
        }
        file.close();
    }

    beginResetModel();
    m_entries.clear();
    for (int index = loadedEntries.size() - 1; index >= 0; --index) {
        m_entries.append(loadedEntries.at(index));
    }
    endResetModel();
    emit countChanged();

    m_nextId = maxId > 0 ? maxId + 1 : 1;
}
