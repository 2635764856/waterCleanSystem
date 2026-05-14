#include "waterlevel.h"


// 构造简单液位演示模型，定时把主液位转移到副液位。
waterLevel::waterLevel(QObject *parent) : QObject(parent)
{
    QTimer *timer = new QTimer(this);
    connect(timer,&QTimer::timeout,this,[this](){
        if(isFlowing)
        {
            setHeight(this->height - 0.01);
            setHeight1(this->height1 + 0.01);
        }
    });

    timer->start(50);
}
