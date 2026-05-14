#ifndef USERINFODIALOG_H
#define USERINFODIALOG_H

#include <QDialog>
#include <QString>

class AuthService;

namespace Ui {
class userInfoDialog;
}

// 用户信息对话框，当前主要用于修改密码。
class userInfoDialog : public QDialog
{
    Q_OBJECT

public:
    // 初始化用户信息界面并绑定认证服务。
    explicit userInfoDialog(AuthService *authService, QWidget *parent = nullptr);
    // 释放用户信息对话框界面资源。
    ~userInfoDialog();
    // 设置当前正在编辑的用户编号。
    void setUid(QString uid);
    // 返回当前正在编辑的用户编号。
    QString getUid();

private slots:
    // 校验旧密码与新密码输入后发起改密请求。
    void submitPasswordChange();
    // 处理后台返回的改密结果。
    void handlePasswordChangeFinished(bool success, const QString &uid, const QString &message);

private:
    Ui::userInfoDialog *ui;
    AuthService *m_authService;
    QString m_uid;
    bool m_changePending = false;
};

#endif // USERINFODIALOG_H
