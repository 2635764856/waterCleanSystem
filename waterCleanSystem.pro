QT       += core gui widgets quickwidgets qml quick sql charts

greaterThan(QT_MAJOR_VERSION, 4): QT += widgets

CONFIG += c++11
DEFINES += PROJECT_ROOT_PATH=\\\"$$PWD\\\"
win32:DEFINES += WINVER=0x0501 _WIN32_WINNT=0x0501
INCLUDEPATH += $$PWD/third_party/libmodbus/src
win32:LIBS += -lws2_32

# You can make your code fail to compile if it uses deprecated APIs.
# In order to do so, uncomment the following line.
#DEFINES += QT_DISABLE_DEPRECATED_BEFORE=0x060000    # disables all the APIs deprecated before Qt 6.0.0

SOURCES += \
    alarmhistoryservice.cpp \
    alarmhistoryworker.cpp \
    authservice.cpp \
    authworker.cpp \
    buttonsignal.cpp \
    connectionitem.cpp \
    datachartservice.cpp \
    datachartworker.cpp \
    devicecanvasscene.cpp \
    devicecanvasview.cpp \
    deviceitem.cpp \
    logindialog.cpp \
    main.cpp \
    mainwindow.cpp \
    modbusrtumaster.cpp \
    operationlogservice.cpp \
    third_party/libmodbus/src/modbus-data.c \
    third_party/libmodbus/src/modbus-rtu.c \
    third_party/libmodbus/src/modbus.c \
    historydataservice.cpp \
    historydataworker.cpp \
    outputdatadialog.cpp \
    pumpcontrol.cpp \
    registerdialog.cpp \
    trashprocessbackend.cpp \
    trashprocessworker.cpp \
    userinfodialog.cpp \
    valvecontrol.cpp \
    waterlevel.cpp

HEADERS += \
    alarmhistoryservice.h \
    alarmhistoryworker.h \
    authservice.h \
    authworker.h \
    buttonsignal.h \
    connectionitem.h \
    datachartservice.h \
    datachartworker.h \
    devicecanvasscene.h \
    devicecanvasview.h \
    deviceitem.h \
    logindialog.h \
    mainwindow.h \
    modbusrtumaster.h \
    operationlogservice.h \
    third_party/libmodbus/src/config.h \
    third_party/libmodbus/src/modbus-version.h \
    third_party/libmodbus/src/modbus-private.h \
    third_party/libmodbus/src/modbus-rtu-private.h \
    third_party/libmodbus/src/modbus-rtu.h \
    third_party/libmodbus/src/modbus-tcp.h \
    third_party/libmodbus/src/modbus.h \
    historydataservice.h \
    historydataworker.h \
    outputdatadialog.h \
    pumpcontrol.h \
    registerdialog.h \
    trashprocessbackend.h \
    trashprocessworker.h \
    userinfodialog.h \
    valvecontrol.h \
    waterlevel.h \
    libmodbus.h

FORMS += \
    logindialog.ui \
    mainwindow.ui \
    outputdatadialog.ui \
    registerdialog.ui \
    userinfodialog.ui

# Default rules for deployment.
qnx: target.path = /tmp/$${TARGET}/bin
else: unix:!android: target.path = /opt/$${TARGET}/bin
!isEmpty(target.path): INSTALLS += target

DISTFILES += \
    third_party/libmodbus/src/COPYING.LESSER

RESOURCES += \
    DeviceIcon.qrc \
    res.qrc
