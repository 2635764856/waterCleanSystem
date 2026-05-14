#include "mainwindow.h"
#include "authservice.h"
#include "logindialog.h"

#include <QApplication>
#include <QSurfaceFormat>
#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>

// 初始化应用、数据库连接与登录主流程入口。
int main(int argc, char *argv[])
{
    QCoreApplication::setAttribute(Qt::AA_ShareOpenGLContexts);

    QApplication a(argc, argv);
    QSqlDatabase m_database = QSqlDatabase::addDatabase("QODBC");
    m_database.setDatabaseName("waterCleanSystem");
    if(m_database.open())
    {
        QSqlQuery initQuery(m_database);
        qDebug()<<"ok";
        initQuery.exec("SET NAMES 'utf8mb4'");
    }else{
        qDebug()<<m_database.lastError();

    }

    AuthService authService;
    MainWindow w(&authService);
    LoginDialog lg(&authService);
    lg.show();
    QObject::connect(&lg,&LoginDialog::CorrectLogin,[&](QString uid){
       w.setUid(uid);
       w.show();
       qDebug()<<w.getUid();
    });
    return a.exec();
}
