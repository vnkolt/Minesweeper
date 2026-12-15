#include <QGuiApplication>
#include <QQmlApplicationEngine>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("Minesweeper"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("Minesweeper"));

    QQmlApplicationEngine engine;
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, [] { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    // Main.qml from the "Minesweeper" QML module (see qt_add_qml_module in CMakeLists.txt)
    engine.loadFromModule("Minesweeper", "Main");

    return app.exec();
}
