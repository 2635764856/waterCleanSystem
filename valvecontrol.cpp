#include "valvecontrol.h"

// 创建旧版阀门状态对象。
valveControl::valveControl(QObject *parent) : QObject(parent)
{

}

// 返回 1 号阀门状态。
bool valveControl::getFlow(){return isFlowing;}

// 设置 1 号阀门状态并发出变更通知。
void valveControl::setFlow(bool status){
    if(isFlowing == status)
    {
        return;
    }
    isFlowing = status;
    emit flowChanged();
    qDebug()<<"status changed";
}

// 切换 1 号阀门状态。
void valveControl::trigerValve()
{
    setFlow(!isFlowing);

}

// 返回 2 号阀门状态。
bool valveControl::getFlow2(){return isFlowing2;}

// 设置 2 号阀门状态并发出变更通知。
void valveControl::setFlow2(bool status){
    if(isFlowing2 == status)
    {
        return;
    }
    isFlowing2 = status;
    emit flowChanged2();
    qDebug()<<"status2 changed";
}

// 切换 2 号阀门状态。
void valveControl::trigerValve2()
{
    setFlow2(!isFlowing2);

}

// 返回 3 号阀门状态。
bool valveControl::getFlow3(){return isFlowing3;}

// 设置 3 号阀门状态并发出变更通知。
void valveControl::setFlow3(bool status){
    if(isFlowing3 == status)
    {
        return;
    }
    isFlowing3 = status;
    emit flowChanged3();
    qDebug()<<"status3 changed";
}

// 切换 3 号阀门状态。
void valveControl::trigerValve3()
{
    setFlow3(!isFlowing3);

}

// 返回 4 号阀门状态。
bool valveControl::getFlow4(){return isFlowing4;}

// 设置 4 号阀门状态并发出变更通知。
void valveControl::setFlow4(bool status){
    if(isFlowing4 == status)
    {
        return;
    }
    isFlowing4 = status;
    emit flowChanged4();
    qDebug()<<"status4 changed";
}

// 切换 4 号阀门状态。
void valveControl::trigerValve4()
{
    setFlow4(!isFlowing4);

}

// 返回 5 号阀门状态。
bool valveControl::getFlow5(){return isFlowing5;}

// 设置 5 号阀门状态并发出变更通知。
void valveControl::setFlow5(bool status){
    if(isFlowing5 == status)
    {
        return;
    }
    isFlowing5 = status;
    emit flowChanged5();
    qDebug()<<"status5 changed";
}

// 切换 5 号阀门状态。
void valveControl::trigerValve5()
{
    setFlow5(!isFlowing5);

}

// 返回 6 号阀门状态。
bool valveControl::getFlow6(){return isFlowing6;}

// 设置 6 号阀门状态并发出变更通知。
void valveControl::setFlow6(bool status){
    if(isFlowing6 == status)
    {
        return;
    }
    isFlowing6 = status;
    emit flowChanged6();
    qDebug()<<"status6 changed";
}

// 切换 6 号阀门状态。
void valveControl::trigerValve6()
{
    setFlow6(!isFlowing6);

}
