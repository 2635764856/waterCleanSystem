#ifndef AUTHWORKER_H
#define AUTHWORKER_H

#include <QObject>
#include <QSqlDatabase>
#include <QString>

// 在独立线程中执行用户认证相关数据库操作。
class AuthWorker : public QObject
{
    Q_OBJECT
public:
    // 创建认证工作对象。
    explicit AuthWorker(QObject *parent = nullptr);
    // 销毁时关闭当前线程持有的数据库连接。
    ~AuthWorker();

public slots:
    // 校验账号和密码是否匹配。
    void login(const QString &account, const QString &password);
    // 验证旧密码后更新为新密码。
    void changePassword(const QString &uid, const QString &oldPassword, const QString &newPassword);
    // 读取当前最大账号并生成下一个注册编号。
    void prepareRegisterUserId();
    // 向用户表写入新注册用户。
    void registerUser(const QString &userName, const QString &password);
    // 主动关闭线程私有数据库连接。
    void closeConnection();

signals:
    // 将登录结果返回给服务层。
    void loginFinished(bool success, const QString &account, const QString &message);
    // 将改密结果返回给服务层。
    void passwordChangeFinished(bool success, const QString &uid, const QString &message);
    // 将预生成的注册编号返回给服务层。
    void registerUserIdReady(bool success, int userId, const QString &message);
    // 将注册执行结果返回给服务层。
    void registerFinished(bool success, int userId, const QString &message);

private:
    // 在当前线程内创建或复用数据库连接。
    bool ensureConnection(QString *errorMessage);

private:
    QSqlDatabase m_database;
    QString m_connectionName;
};

#endif // AUTHWORKER_H
