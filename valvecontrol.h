#ifndef VALVECONTROL_H
#define VALVECONTROL_H

#include <QObject>
#include<QDebug>

// 维护旧版页面中 6 个阀门的简单流动状态。
class valveControl : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool isFlowing READ getFlow WRITE setFlow NOTIFY flowChanged)
    Q_PROPERTY(bool isFlowing2 READ getFlow2 WRITE setFlow2 NOTIFY flowChanged2)
    Q_PROPERTY(bool isFlowing3 READ getFlow3 WRITE setFlow3 NOTIFY flowChanged3)
    Q_PROPERTY(bool isFlowing4 READ getFlow4 WRITE setFlow4 NOTIFY flowChanged4)
    Q_PROPERTY(bool isFlowing5 READ getFlow5 WRITE setFlow5 NOTIFY flowChanged5)
    Q_PROPERTY(bool isFlowing6 READ getFlow6 WRITE setFlow6 NOTIFY flowChanged6)
public:
    // 创建阀门状态对象。
    explicit valveControl(QObject *parent = nullptr);
    // 返回 1 号阀门状态。
    bool getFlow();
    // 设置 1 号阀门状态并在变化时通知界面。
    void setFlow(bool status);
    // 切换 1 号阀门状态。
    Q_INVOKABLE void trigerValve();

    // 返回 2 号阀门状态。
    bool getFlow2();
    // 设置 2 号阀门状态并在变化时通知界面。
    void setFlow2(bool status);
    // 切换 2 号阀门状态。
    Q_INVOKABLE void trigerValve2();

    // 返回 3 号阀门状态。
    bool getFlow3();
    // 设置 3 号阀门状态并在变化时通知界面。
    void setFlow3(bool status);
    // 切换 3 号阀门状态。
    Q_INVOKABLE void trigerValve3();

    // 返回 4 号阀门状态。
    bool getFlow4();
    // 设置 4 号阀门状态并在变化时通知界面。
    void setFlow4(bool status);
    // 切换 4 号阀门状态。
    Q_INVOKABLE void trigerValve4();

    // 返回 5 号阀门状态。
    bool getFlow5();
    // 设置 5 号阀门状态并在变化时通知界面。
    void setFlow5(bool status);
    // 切换 5 号阀门状态。
    Q_INVOKABLE void trigerValve5();

    // 返回 6 号阀门状态。
    bool getFlow6();
    // 设置 6 号阀门状态并在变化时通知界面。
    void setFlow6(bool status);
    // 切换 6 号阀门状态。
    Q_INVOKABLE void trigerValve6();

signals:
    // 通知界面 1 号阀门状态已变化。
    void flowChanged();
    // 通知界面 2 号阀门状态已变化。
    void flowChanged2();
    // 通知界面 3 号阀门状态已变化。
    void flowChanged3();
    // 通知界面 4 号阀门状态已变化。
    void flowChanged4();
    // 通知界面 5 号阀门状态已变化。
    void flowChanged5();
    // 通知界面 6 号阀门状态已变化。
    void flowChanged6();

private:
    bool isFlowing = false;
    bool isFlowing2 = false;
    bool isFlowing3 = false;
    bool isFlowing4 = false;
    bool isFlowing5 = false;
    bool isFlowing6 = false;

};

#endif // VALVECONTROL_H
