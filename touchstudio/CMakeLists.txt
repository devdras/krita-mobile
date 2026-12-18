set(KRITA_TOUCHSTUDIO_SOURCES
    TouchStudioPlugin.cpp
    TouchStudioController.cpp
    TouchStudioOverlay.cpp
    TouchStudioImageProvider.cpp
)

qt_add_resources(KRITA_TOUCHSTUDIO_SOURCES touchstudio.qrc)

kis_add_library(kritatouchstudio MODULE ${KRITA_TOUCHSTUDIO_SOURCES})
target_link_libraries(kritatouchstudio
    kritaui
    kritaqmlwidgets
    Qt${QT_MAJOR_VERSION}::Quick
    Qt${QT_MAJOR_VERSION}::QuickWidgets
    Qt${QT_MAJOR_VERSION}::QuickControls2
    Qt${QT_MAJOR_VERSION}::Qml
)

if (ANDROID AND QT_MAJOR_VERSION STREQUAL "5")
    target_link_libraries(kritatouchstudio Qt5::AndroidExtras)
endif()

install(TARGETS kritatouchstudio DESTINATION ${KRITA_PLUGIN_INSTALL_DIR})
