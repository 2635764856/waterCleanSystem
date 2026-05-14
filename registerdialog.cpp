#include "registerdialog.h"

#include <QMessageBox>

#include "authservice.h"
#include "ui_registerdialog.h"

// 初始化注册界面，并在打开时预取一个新的账号编号。
RegisterDialog::RegisterDialog(AuthService *authService, QWidget *parent)
    : QDialog(parent)
    , ui(new Ui::RegisterDialog)
    , m_authService(authService)
{
    ui->setupUi(this);
    ui->AccountLineEdit->setEnabled(false);

    connect(ui->CancelButton, &QPushButton::clicked, this, [=]() {
        emit returnLogin();
        this->close();
    });
    connect(ui->RegisterButton, &QPushButton::clicked, this, &RegisterDialog::submitRegister);

    if (m_authService != nullptr) {
        connect(m_authService, &AuthService::registerUserIdReady,
                this, &RegisterDialog::handleRegisterUserIdReady);
        connect(m_authService, &AuthService::registerFinished,
                this, &RegisterDialog::handleRegisterFinished);
    }

    requestNextUserId();
}

// 销毁注册界面资源。
RegisterDialog::~RegisterDialog()
{
    delete ui;
}

// 防止重复申请账号编号，并在等待期间禁用注册按钮。
void RegisterDialog::requestNextUserId()
{
    if (m_loadingUserId || m_authService == nullptr) {
        return;
    }

    m_loadingUserId = true;
    ui->RegisterButton->setEnabled(false);
    ui->AccountLineEdit->clear();
    m_authService->requestRegisterUserId();
}

// 校验用户名与两次密码输入后发起注册请求。
void RegisterDialog::submitRegister()
{
    if (m_registerPending || m_loadingUserId || m_authService == nullptr) {
        return;
    }

    const QString userName = ui->UserNameLineEdit->text().trimmed();
    const QString password = ui->PasswdLineEdit->text();
    const QString confirmPassword = ui->PasswdCheckLineEdit->text();

    if (userId <= 0) {
        QMessageBox::critical(this, QStringLiteral("Error"), QStringLiteral("User id is not ready."));
        return;
    }

    if (userName.isEmpty() || password.isEmpty()) {
        QMessageBox::critical(this,
                              QStringLiteral("错误"),
                              QStringLiteral("用户名和密码不可为空"));
        return;
    }

    if (password != confirmPassword) {
        QMessageBox::critical(this,
                              QStringLiteral("错误"),
                              QStringLiteral("密码错误"));
        return;
    }

    m_registerPending = true;
    ui->RegisterButton->setEnabled(false);
    m_authService->requestRegisterUser(userName, password);
}

// 用后台返回的新账号编号刷新只读账号输入框。
void RegisterDialog::handleRegisterUserIdReady(bool success, int nextUserId, const QString &message)
{
    if (!m_loadingUserId) {
        return;
    }

    m_loadingUserId = false;
    ui->RegisterButton->setEnabled(true);

    if (!success) {
        QMessageBox::critical(this, QStringLiteral("注册失败"), message);
        return;
    }

    userId = nextUserId;
    ui->AccountLineEdit->setText(QString::number(userId));
}

// 注册成功后清空输入框并继续预取下一个账号编号。
void RegisterDialog::handleRegisterFinished(bool success, int registeredUserId, const QString &message)
{
    if (!m_registerPending) {
        return;
    }

    m_registerPending = false;
    ui->RegisterButton->setEnabled(true);

    if (!success) {
        QMessageBox::critical(this, QStringLiteral("注册失败"), message);
        requestNextUserId();
        return;
    }

    userId = registeredUserId;
    ui->AccountLineEdit->setText(QString::number(userId));
    ui->UserNameLineEdit->clear();
    ui->PasswdLineEdit->clear();
    ui->PasswdCheckLineEdit->clear();

    QMessageBox::information(this,
                             QStringLiteral("成功"),
                             QStringLiteral("用户注册成功"));
    requestNextUserId();
}
