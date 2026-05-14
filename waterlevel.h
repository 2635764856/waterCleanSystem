#ifndef WATERLEVEL_H
#define WATERLEVEL_H

#include <QObject>
#include<QTimer>
#include"valvecontrol.h"

// 旧版示意流程中用于驱动双液位联动变化的简单模型。
class waterLevel : public QObject
{
    Q_OBJECT
    Q_PROPERTY(double height READ getHeight WRITE setHeight NOTIFY heightChange)
    Q_PROPERTY(double height1 READ getHeight1 WRITE setHeight1 NOTIFY heightChange1)
public:
    // 创建液位对象并启动简单的定时变化逻辑。
    explicit waterLevel(QObject *parent = nullptr);
    // 返回主液位高度。
    double getHeight(){return this->height;}
    // 设置主液位高度并在变化时通知界面。
    void setHeight(double height){
        if(height == this->height || height < 0)
        {
            return;
        }
        this->height = height;
        emit heightChange();
    }

    // 返回副液位高度。
    double getHeight1(){return this->height1;}
    // 设置副液位高度并在变化时通知界面。
    void setHeight1(double height){
        if(height == this->height1 || height < 0)
        {
            return;
        }
        this->height1 = height;
        emit heightChange1();
    }
    // 设置系统是否允许液位流动。
    void setPowered(bool status)
    {
        if(status == isPowered)
        {
            return;
        }
        isPowered = status;
    }
    // 设置当前是否存在流动，并受供电影响。
    void setFlowing(bool status)
    {
        if(isFlowing == status && isPowered)
        {
            return;
        }
        isFlowing = status && isPowered;
    }
    // 触发旧版图表切换信号。
    void trigerChartLine(){
        emit dataChartLine();
    }
signals:
    // 通知主液位变化。
    void heightChange();
    // 通知副液位变化。
    void heightChange1();
    // 通知旧版页面切换到图表视图。
    void dataChartLine();
private:
    double height = 2.5;
    double height1 = 0;
    bool isFlowing = false;
    bool isPowered = false;

};

#endif // WATERLEVEL_H
