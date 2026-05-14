#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQmlError>
#include <QQuickItem>
#include <cstdio>

// 用于快速探测指定 QML 页面是否可以独立加载的调试入口。
int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    QQmlEngine engine;
    QQmlComponent component(&engine, QUrl::fromLocalFile(QStringLiteral("D:/myQtCode/waterCleanSystem/PlayGround/alarmHistory.qml")));

    std::fprintf(stderr, "status: %d\n", int(component.status()));
    if (!component.errors().isEmpty()) {
        for (const QQmlError &error : component.errors()) {
            std::fprintf(stderr, "%s\n", error.toString().toLocal8Bit().constData());
        }
        return 1;
    }

    QObject *object = component.create();
    std::fprintf(stderr, "created: %s\n", object != nullptr ? "true" : "false");

    if (auto *item = qobject_cast<QQuickItem *>(object)) {
        std::fprintf(stderr, "size: %.1f %.1f implicit: %.1f %.1f\n",
                     item->width(), item->height(), item->implicitWidth(), item->implicitHeight());
    }

    delete object;
    return 0;
}
