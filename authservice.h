#ifndef AUTHSERVICE_H
#define AUTHSERVICE_H

#include <QObject>
#include <QThread>
#include <QString>

class AuthWorker;

// 负责把登录、注册和改密请求转发到后台认证线程。
class AuthService : public QObject
{
    Q_OBJECT
public:
    // 初始化认证工作线程及其信号连接。
    explicit AuthService(QObject *parent = nullptr);
    // 退出前同步回收工作线程与数据库连接。
    ~AuthService();

    // 发起一次用户登录请求。
    void requestLogin(const QString &account, const QString &password);
    // 发起一次密码修改请求。
    void requestPasswordChange(const QString &uid, const QString &oldPassword, const QString &newPassword);
    // 请求后台预先分配下一个注册账号编号。
    void requestRegisterUserId();
    // 发起一次用户注册请求。
    void requestRegisterUser(const QString &userName, const QString &password);

signals:
    // 将登录请求异步派发给工作线程。
    void loginRequested(const QString &account, const QString &password);
    // 将改密请求异步派发给工作线程。
    void passwordChangeRequested(const QString &uid, const QString &oldPassword, const QString &newPassword);
    // 通知工作线程准备新的注册编号。
    void registerUserIdRequested();
    // 将注册请求异步派发给工作线程。
    void registerRequested(const QString &userName, const QString &password);
    // 返回登录结果给界面层。
    void loginFinished(bool success, const QString &account, const QString &message);
    // 返回改密结果给界面层。
    void passwordChangeFinished(bool success, const QString &uid, const QString &message);
    // 返回预分配的注册编号给界面层。
    void registerUserIdReady(bool success, int userId, const QString &message);
    // 返回注册结果给界面层。
    void registerFinished(bool success, int userId, const QString &message);

private:
    QThread m_workerThread;
    AuthWorker *m_worker;
};

#endif // AUTHSERVICE_H
