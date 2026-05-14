#ifndef PUMPCONTROL_H
#define PUMPCONTROL_H

#include <QObject>
#include<QDebug>

// 维护旧版页面中 4 台水泵的简单开关状态。
class pumpControl : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool isRunning1 READ getStatus1 WRITE setStatus1 NOTIFY status1Changed)
    Q_PROPERTY(bool isRunning2 READ getStatus2 WRITE setStatus2 NOTIFY status2Changed)
    Q_PROPERTY(bool isRunning3 READ getStatus3 WRITE setStatus3 NOTIFY status3Changed)
    Q_PROPERTY(bool isRunning4 READ getStatus4 WRITE setStatus4 NOTIFY status4Changed)
public:
    // 创建水泵状态对象。
    explicit pumpControl(QObject *parent = nullptr);
    // 返回 1 号水泵状态。
    bool getStatus1(){return isRunning1;}
    // 设置 1 号水泵状态并在变化时通知界面。
    void setStatus1(bool status);
    // 切换 1 号水泵状态。
    Q_INVOKABLE void trigerPump1();

    // 返回 2 号水泵状态。
    bool getStatus2(){return isRunning2;}
    // 设置 2 号水泵状态并在变化时通知界面。
    void setStatus2(bool status);
    // 切换 2 号水泵状态。
    Q_INVOKABLE void trigerPump2();

    // 返回 3 号水泵状态。
    bool getStatus3(){return isRunning3;}
    // 设置 3 号水泵状态并在变化时通知界面。
    void setStatus3(bool status);
    // 切换 3 号水泵状态。
    Q_INVOKABLE void trigerPump3();

    // 返回 4 号水泵状态。
    bool getStatus4(){return isRunning4;}
    // 设置 4 号水泵状态并在变化时通知界面。
    void setStatus4(bool status);
    // 切换 4 号水泵状态。
    Q_INVOKABLE void trigerPump4();
signals:
    // 通知界面 1 号水泵状态已变化。
    void status1Changed();
    // 通知界面 2 号水泵状态已变化。
    void status2Changed();
    // 通知界面 3 号水泵状态已变化。
    void status3Changed();
    // 通知界面 4 号水泵状态已变化。
    void status4Changed();
private:
    bool isRunning1 = false;
    bool isRunning2 = false;
    bool isRunning3 = false;
    bool isRunning4 = false;
};

#endif // PUMPCONTROL_H
