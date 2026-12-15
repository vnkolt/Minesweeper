cmake_minimum_required(VERSION 3.21)

project(Minesweeper VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2)
find_package(Qt6 6.5 OPTIONAL_COMPONENTS Test)

qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(appMinesweeper
    src/main.cpp
)

set(QML_SOURCES
    qml/Main.qml
    qml/AppTheme.qml
    qml/Cell.qml
    qml/Hud.qml
    qml/CounterDisplay.qml
    qml/DifficultySelector.qml
    qml/GameOverBanner.qml
    qml/FlagIcon.qml
    qml/MineIcon.qml
)

# Place QML files at the module root (without the qml/ prefix) so they all
# see each other and the AppTheme singleton through the module's qmldir.
foreach(qml_file IN LISTS QML_SOURCES)
    get_filename_component(qml_name ${qml_file} NAME)
    set_source_files_properties(${qml_file} PROPERTIES QT_RESOURCE_ALIAS ${qml_name})
endforeach()

# AppTheme.qml - singleton with the color palette and difficulty levels
set_source_files_properties(qml/AppTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(appMinesweeper
    URI Minesweeper
    VERSION 1.0
    SOURCES
        src/boardmodel.h
        src/boardmodel.cpp
    QML_FILES
        ${QML_SOURCES}
)

target_include_directories(appMinesweeper PRIVATE src)

target_link_libraries(appMinesweeper PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
)

set_target_properties(appMinesweeper PROPERTIES
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE TRUE
)

# ---------- Unit tests for the game logic ----------
if(Qt6Test_FOUND)
    enable_testing()
    qt_add_executable(tst_boardmodel
        tests/tst_boardmodel.cpp
        src/boardmodel.h
        src/boardmodel.cpp
    )
    target_include_directories(tst_boardmodel PRIVATE src)
    target_link_libraries(tst_boardmodel PRIVATE Qt6::Core Qt6::Qml Qt6::Test)
    add_test(NAME tst_boardmodel COMMAND tst_boardmodel)
endif()

include(GNUInstallDirs)
install(TARGETS appMinesweeper
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
