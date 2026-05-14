#ifndef LOGINDIALOG_H
#define LOGINDIALOG_H

#include <QDialog>
#include <QString>

#include "registerdialog.h"

class AuthService;

namespace Ui {
class LoginDialog;
}

// 登录对话框，负责收集账号密码并等待认证结果。
class LoginDialog : public QDialog
{
    Q_OBJECT

public:
    // 初始化登录界面并绑定认证服务。
    explicit LoginDialog(AuthService *authService, QWidget *parent = nullptr);
    // 释放登录对话框界面资源。
    ~LoginDialog();
    // 返回当前登录账号。
    QString getId();
    // 返回当前登录用户名缓存。
    QString getName();

private slots:
    // 校验输入后向认证服务发起登录请求。
    void submitLogin();
    // 处理认证服务返回的登录结果。
    void handleLoginFinished(bool success, const QString &account, const QString &message);

signals:
    // 登录成功后将账号通知主窗口。
    void CorrectLogin(QString account);
    // 预留的跳转注册信号。
    void toRegister();

private:
    Ui::LoginDialog *ui;
    AuthService *m_authService;
    QString m_account;
    QString m_name;
    bool m_loginPending = false;
    RegisterDialog rd;
};

#endif // LOGINDIALOG_H
