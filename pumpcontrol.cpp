#include "pumpcontrol.h"

// 创建旧版水泵状态对象。
pumpControl::pumpControl(QObject *parent) : QObject(parent)
{

}

// 设置 1 号水泵状态并发出变更通知。
void pumpControl::setStatus1(bool status)
{
    if(status == isRunning1)
    {
        return;
    }
    isRunning1 = status;
    emit status1Changed();
}

// 切换 1 号水泵状态。
void pumpControl::trigerPump1()
{
    setStatus1(!isRunning1);
    qDebug()<<"pump1 status changed";
}

// 设置 2 号水泵状态并发出变更通知。
void pumpControl::setStatus2(bool status)
{
    if(status == isRunning2)
    {
        return;
    }
    isRunning2 = status;
    emit status2Changed();
}

// 切换 2 号水泵状态。
void pumpControl::trigerPump2()
{
    setStatus2(!isRunning2);
    qDebug()<<"pump2 status changed";
}

// 设置 3 号水泵状态并发出变更通知。
void pumpControl::setStatus3(bool status)
{
    if(status == isRunning3)
    {
        return;
    }
    isRunning3 = status;
    emit status3Changed();
}

// 切换 3 号水泵状态。
void pumpControl::trigerPump3()
{
    setStatus3(!isRunning3);
    qDebug()<<"pump3 status changed";
}

// 设置 4 号水泵状态并发出变更通知。
void pumpControl::setStatus4(bool status)
{
    if(status == isRunning4)
    {
        return;
    }
    isRunning4 = status;
    emit status4Changed();
}

// 切换 4 号水泵状态。
void pumpControl::trigerPump4()
{
    setStatus4(!isRunning4);
    qDebug()<<"pump4 status changed";
}
