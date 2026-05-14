#include "authservice.h"

#include <QMetaObject>

#include "authworker.h"

// 创建认证后台线程，并把所有界面请求转成异步数据库任务。
AuthService::AuthService(QObject *parent)
    : QObject(parent)
    , m_worker(new AuthWorker)
{
    m_worker->moveToThread(&m_workerThread);

    connect(&m_workerThread, &QThread::finished, m_worker, &QObject::deleteLater);
    connect(this, &AuthService::loginRequested, m_worker, &AuthWorker::login, Qt::QueuedConnection);
    connect(this, &AuthService::passwordChangeRequested, m_worker, &AuthWorker::changePassword, Qt::QueuedConnection);
    connect(this, &AuthService::registerUserIdRequested,
            m_worker, &AuthWorker::prepareRegisterUserId, Qt::QueuedConnection);
    connect(this, &AuthService::registerRequested,
            m_worker, &AuthWorker::registerUser, Qt::QueuedConnection);
    connect(m_worker, &AuthWorker::loginFinished, this, &AuthService::loginFinished);
    connect(m_worker, &AuthWorker::passwordChangeFinished, this, &AuthService::passwordChangeFinished);
    connect(m_worker, &AuthWorker::registerUserIdReady, this, &AuthService::registerUserIdReady);
    connect(m_worker, &AuthWorker::registerFinished, this, &AuthService::registerFinished);

    m_workerThread.start();
}

// 析构时阻塞等待工作线程退出，避免数据库连接悬空。
AuthService::~AuthService()
{
    if (m_workerThread.isRunning()) {
        QMetaObject::invokeMethod(m_worker, "closeConnection", Qt::BlockingQueuedConnection);
        m_workerThread.quit();
        m_workerThread.wait();
    }
}

// 把登录请求派发到后台线程。
void AuthService::requestLogin(const QString &account, const QString &password)
{
    emit loginRequested(account, password);
}

// 把改密请求派发到后台线程。
void AuthService::requestPasswordChange(const QString &uid, const QString &oldPassword, const QString &newPassword)
{
    emit passwordChangeRequested(uid, oldPassword, newPassword);
}

// 请求后台计算新的注册账号编号。
void AuthService::requestRegisterUserId()
{
    emit registerUserIdRequested();
}

// 把注册请求派发到后台线程。
void AuthService::requestRegisterUser(const QString &userName, const QString &password)
{
    emit registerRequested(userName, password);
}
