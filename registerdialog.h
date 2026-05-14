#ifndef REGISTERDIALOG_H
#define REGISTERDIALOG_H

#include <QDialog>
#include <QString>

class AuthService;

namespace Ui {
class RegisterDialog;
}

// 注册对话框，负责申请新账号并提交注册信息。
class RegisterDialog : public QDialog
{
    Q_OBJECT

public:
    // 初始化注册界面并绑定认证服务。
    explicit RegisterDialog(AuthService *authService, QWidget *parent = nullptr);
    // 释放注册对话框界面资源。
    ~RegisterDialog();
    // 主动请求后台分配下一个可用账号。
    void requestNextUserId();

signals:
    // 通知登录框重新显示。
    void returnLogin();

private slots:
    // 校验表单并向认证服务提交注册请求。
    void submitRegister();
    // 接收后台返回的新账号编号。
    void handleRegisterUserIdReady(bool success, int userId, const QString &message);
    // 接收后台返回的注册结果。
    void handleRegisterFinished(bool success, int userId, const QString &message);

private:
    Ui::RegisterDialog *ui;
    AuthService *m_authService;
    int userId = 0;
    bool m_loadingUserId = false;
    bool m_registerPending = false;
};

#endif // REGISTERDIALOG_H
