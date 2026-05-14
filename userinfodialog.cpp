#include "userinfodialog.h"

#include <QMessageBox>

#include "authservice.h"
#include "ui_userinfodialog.h"

// 初始化用户信息界面，并绑定改密回调。
userInfoDialog::userInfoDialog(AuthService *authService, QWidget *parent)
    : QDialog(parent)
    , ui(new Ui::userInfoDialog)
    , m_authService(authService)
{
    ui->setupUi(this);

    ui->accountLineEdit->setEnabled(false);
    connect(ui->changeButton, &QPushButton::clicked, this, &userInfoDialog::submitPasswordChange);
    if (m_authService != nullptr) {
        connect(m_authService, &AuthService::passwordChangeFinished,
                this, &userInfoDialog::handlePasswordChangeFinished);
    }
}

// 销毁用户信息界面资源。
userInfoDialog::~userInfoDialog()
{
    delete ui;
}

// 设置当前正在修改密码的用户编号。
void userInfoDialog::setUid(QString uid)
{
    this->m_uid = uid;
    ui->accountLineEdit->setText(m_uid);
}

// 返回当前正在编辑的用户编号。
QString userInfoDialog::getUid()
{
    return this->m_uid;
}

// 校验旧密码、新密码和确认密码后发起改密请求。
void userInfoDialog::submitPasswordChange()
{
    if (m_changePending || m_authService == nullptr) {
        return;
    }

    if (m_uid.isEmpty()) {
        QMessageBox::critical(this, QStringLiteral("错误"), QStringLiteral("用户id为空"));
        return;
    }

    const QString oldPassword = ui->passwdLineEdit->text();
    const QString newPassword = ui->passwdChangedLineEdit->text();
    const QString confirmPassword = ui->passwdCheckLineEdit->text();

    if (oldPassword.isEmpty() || newPassword.isEmpty() || confirmPassword.isEmpty()) {
        QMessageBox::critical(this,
                              QStringLiteral("错误"),
                              QStringLiteral("密码不可为空"));
        return;
    }

    if (newPassword != confirmPassword) {
        QMessageBox::critical(this,
                              QStringLiteral("错误"),
                              QStringLiteral("两次输入密码不一致"));
        return;
    }

    m_changePending = true;
    ui->changeButton->setEnabled(false);
    m_authService->requestPasswordChange(m_uid, oldPassword, newPassword);
}

// 仅处理当前用户的改密回调，并在成功后清空密码框。
void userInfoDialog::handlePasswordChangeFinished(bool success, const QString &uid, const QString &message)
{
    if (!m_changePending || uid != m_uid) {
        return;
    }

    m_changePending = false;
    ui->changeButton->setEnabled(true);

    if (success) {
        ui->passwdLineEdit->clear();
        ui->passwdChangedLineEdit->clear();
        ui->passwdCheckLineEdit->clear();
        QMessageBox::information(this,
                                 QStringLiteral("成功"),
                                 QStringLiteral("密码修改成功"));
        return;
    }

    QMessageBox::critical(this, QStringLiteral("密码修改失败"), message);
}
