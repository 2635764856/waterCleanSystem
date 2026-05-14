#include "authworker.h"

#include <QSqlError>
#include <QSqlQuery>
#include <QSqlDatabase>
#include <QThread>
#include <QVariant>

// 创建认证工作对象，真正的数据库连接在首次使用时建立。
AuthWorker::AuthWorker(QObject *parent)
    : QObject(parent)
{
}

// 销毁前关闭线程私有数据库连接。
AuthWorker::~AuthWorker()
{
    closeConnection();
}

// 校验账号密码是否能在用户表中匹配到记录。
void AuthWorker::login(const QString &account, const QString &password)
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit loginFinished(false, account, errorMessage);
        return;
    }

    QSqlQuery query(m_database);
    query.prepare("select uid from UserInfo where uid=:acc and upasswd=:pwd");
    query.bindValue(":acc", account);
    query.bindValue(":pwd", password);

    if (!query.exec()) {
        emit loginFinished(false, account, query.lastError().text());
        return;
    }

    if (!query.next()) {
        emit loginFinished(false, account, QStringLiteral("Account or password is incorrect."));
        return;
    }

    emit loginFinished(true, account, QString());
}

// 先验证旧密码，再执行密码更新。
void AuthWorker::changePassword(const QString &uid, const QString &oldPassword, const QString &newPassword)
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit passwordChangeFinished(false, uid, errorMessage);
        return;
    }

    QSqlQuery query(m_database);
    query.prepare("select upasswd from UserInfo where uid=:uid");
    query.bindValue(":uid", uid);

    if (!query.exec()) {
        emit passwordChangeFinished(false, uid, query.lastError().text());
        return;
    }

    if (!query.next()) {
        emit passwordChangeFinished(false, uid, QStringLiteral("用户不存在"));
        return;
    }

    if (query.value(0).toString() != oldPassword) {
        emit passwordChangeFinished(false, uid, QStringLiteral("密码输入错误"));
        return;
    }

    QSqlQuery updateQuery(m_database);
    updateQuery.prepare("update UserInfo set upasswd=:newPassword where uid=:uid");
    updateQuery.bindValue(":newPassword", newPassword);
    updateQuery.bindValue(":uid", uid);

    if (!updateQuery.exec()) {
        emit passwordChangeFinished(false, uid, updateQuery.lastError().text());
        return;
    }

    emit passwordChangeFinished(true, uid, QString());
}

// 读取当前最大 uid，生成下一个可注册编号。
void AuthWorker::prepareRegisterUserId()
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit registerUserIdReady(false, 0, errorMessage);
        return;
    }

    QSqlQuery query(m_database);
    query.prepare("select MAX(uid) from UserInfo");
    if (!query.exec()) {
        emit registerUserIdReady(false, 0, query.lastError().text());
        return;
    }

    int nextUserId = 1;
    if (query.next()) {
        nextUserId = query.value(0).toInt() + 1;
    }

    emit registerUserIdReady(true, nextUserId, QString());
}

// 插入一条新的用户记录，使用当前最大 uid 的下一号。
void AuthWorker::registerUser(const QString &userName, const QString &password)
{
    QString errorMessage;
    if (!ensureConnection(&errorMessage)) {
        emit registerFinished(false, 0, errorMessage);
        return;
    }

    QSqlQuery query(m_database);
    query.prepare("select MAX(uid) from UserInfo");
    if (!query.exec()) {
        emit registerFinished(false, 0, query.lastError().text());
        return;
    }

    int nextUserId = 1;
    if (query.next()) {
        nextUserId = query.value(0).toInt() + 1;
    }

    QSqlQuery insertQuery(m_database);
    insertQuery.prepare("insert into UserInfo (uid,upasswd,uname) VALUES (:uid,:upasswd,:uname)");
    insertQuery.bindValue(":uid", nextUserId);
    insertQuery.bindValue(":upasswd", password);
    insertQuery.bindValue(":uname", userName);

    if (!insertQuery.exec()) {
        emit registerFinished(false, nextUserId, insertQuery.lastError().text());
        return;
    }

    emit registerFinished(true, nextUserId, QString());
}

// 显式关闭并移除当前线程独享的数据库连接。
void AuthWorker::closeConnection()
{
    if (!m_connectionName.isEmpty()) {
        if (m_database.isValid() && m_database.isOpen()) {
            m_database.close();
        }
        m_database = QSqlDatabase();
        if (QSqlDatabase::contains(m_connectionName)) {
            QSqlDatabase::removeDatabase(m_connectionName);
        }
        m_connectionName.clear();
    }
}

// 每个工作线程维护独立连接名，避免跨线程共享连接。
bool AuthWorker::ensureConnection(QString *errorMessage)
{
    if (m_connectionName.isEmpty()) {
        m_connectionName = QStringLiteral("auth_connection_%1")
                .arg(reinterpret_cast<quintptr>(QThread::currentThreadId()));
    }

    if (m_database.isValid() && m_database.isOpen()) {
        return true;
    }

    if (QSqlDatabase::contains(m_connectionName)) {
        m_database = QSqlDatabase::database(m_connectionName);
    } else {
        m_database = QSqlDatabase::addDatabase(QStringLiteral("QODBC"), m_connectionName);
        m_database.setDatabaseName(QStringLiteral("waterCleanSystem"));
    }

    if (!m_database.open()) {
        if (errorMessage != nullptr) {
            *errorMessage = m_database.lastError().text();
        }
        return false;
    }

    QSqlQuery initQuery(m_database);
    initQuery.exec(QStringLiteral("SET NAMES 'utf8mb4'"));
    return true;
}
