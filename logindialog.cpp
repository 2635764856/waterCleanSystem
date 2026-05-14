#include "logindialog.h"

#include <QMessageBox>

#include "authservice.h"
#include "ui_logindialog.h"

// 初始化登录界面，并接好登录与注册跳转逻辑。
LoginDialog::LoginDialog(AuthService *authService, QWidget *parent)
    : QDialog(parent)
    , ui(new Ui::LoginDialog)
    , m_authService(authService)
    , rd(authService, this)
{
    ui->setupUi(this);

    connect(ui->loginButton, &QPushButton::clicked, this, &LoginDialog::submitLogin);
    if (m_authService != nullptr) {
        connect(m_authService, &AuthService::loginFinished, this, &LoginDialog::handleLoginFinished);
    }

    connect(ui->registerButton, &QPushButton::clicked, this, [=]() {
        rd.requestNextUserId();
        rd.show();
        this->hide();
    });
    connect(&rd, &RegisterDialog::returnLogin, this, [=]() {
        this->show();
    });
}

// 销毁登录界面资源。
LoginDialog::~LoginDialog()
{
    delete ui;
}

// 返回当前登录账号。
QString LoginDialog::getId()
{
    return this->m_account;
}

// 返回当前缓存的用户名。
QString LoginDialog::getName()
{
    return this->m_name;
}

// 校验输入后发起异步登录请求，并暂时禁用登录按钮。
void LoginDialog::submitLogin()
{
    if (m_loginPending || m_authService == nullptr) {
        return;
    }

    m_account = ui->accountLineEdit->text().trimmed();
    const QString password = ui->passwdLineEdit->text();
    if (m_account.isEmpty() || password.isEmpty()) {
        QMessageBox::critical(this,
                              QStringLiteral("Error"),
                              QStringLiteral("Account and password are required."));
        return;
    }

    m_loginPending = true;
    ui->loginButton->setEnabled(false);
    m_authService->requestLogin(m_account, password);
}

// 只处理当前待登录账号的回调结果。
void LoginDialog::handleLoginFinished(bool success, const QString &account, const QString &message)
{
    if (!m_loginPending || account != m_account) {
        return;
    }

    m_loginPending = false;
    ui->loginButton->setEnabled(true);

    if (success) {
        emit CorrectLogin(account);
        accept();
        return;
    }

    QMessageBox::critical(this, QStringLiteral("Login Failed"), message);
}
