# SPDX-License-Identifier: GPL-3.0-or-later
qt_add_executable(wpe-linux main.cpp appcontroller.cpp models.cpp dbusapi.cpp)

set_source_files_properties(qml/Elements.js PROPERTIES QT_QML_SKIP_QMLDIR_ENTRY TRUE)
qt_add_qml_module(wpe-linux
    URI WpeLinux
    VERSION 1.0
    RESOURCE_PREFIX /qt/qml
    NO_PLUGIN
    QML_FILES
        qml/CreatorPage.qml
        qml/CommunityPage.qml
        qml/Main.qml
        qml/WorkshopPage.qml
        qml/LibraryPage.qml
        qml/SettingsPage.qml
        qml/WallpaperCard.qml
        qml/DetailPanel.qml
        qml/TypeBadge.qml
        qml/SteamLoginDialog.qml
        qml/OnboardingDialog.qml
        qml/ToastBar.qml
        qml/StatusRow.qml
        qml/Section.qml
        qml/PageHeader.qml
        qml/SearchBox.qml
        qml/UiIcon.qml
        qml/EmptyState.qml
        qml/CardGrid.qml
        qml/ChangeList.qml
        qml/WhatsNewDialog.qml
        qml/CatalogPanel.qml
        qml/PanelClose.qml
        qml/Thumbnailer.qml
        qml/Elements.js
)

# GNOME Shell extension + Plasma wallpaper plugin ship inside the binary and get installed on demand.
qt_add_resources(wpe-linux ext_gnome PREFIX "/ext/gnome-shell"
    BASE ${CMAKE_SOURCE_DIR}/extensions/gnome-shell
    FILES ${CMAKE_SOURCE_DIR}/extensions/gnome-shell/metadata.json ${CMAKE_SOURCE_DIR}/extensions/gnome-shell/extension.js)
qt_add_resources(wpe-linux ext_plasma PREFIX "/ext/plasma"
    BASE ${CMAKE_SOURCE_DIR}/extensions/plasma/org.wpelinux.video
    FILES ${CMAKE_SOURCE_DIR}/extensions/plasma/org.wpelinux.video/metadata.json
          ${CMAKE_SOURCE_DIR}/extensions/plasma/org.wpelinux.video/contents/ui/main.qml
          ${CMAKE_SOURCE_DIR}/extensions/plasma/org.wpelinux.video/contents/config/main.xml)
# Everything the QML loads by path. The tests use it too.
function(wpe_add_ui_resources target)
    set(app ${CMAKE_SOURCE_DIR}/src/app)
    file(GLOB icons CONFIGURE_DEPENDS ${CMAKE_SOURCE_DIR}/data/icons/*.png)
    file(GLOB style CONFIGURE_DEPENDS ${app}/style/*.qml ${app}/style/qmldir)
    qt_add_resources(${target} changelog PREFIX "/" BASE ${CMAKE_SOURCE_DIR} FILES ${CMAKE_SOURCE_DIR}/CHANGELOG.md)
    qt_add_resources(${target} icons PREFIX "/icons" BASE ${CMAKE_SOURCE_DIR}/data FILES ${CMAKE_SOURCE_DIR}/data/wpe-linux.png)
    qt_add_resources(${target} ui_icons PREFIX "/icons/ui" BASE ${CMAKE_SOURCE_DIR}/data/icons FILES ${icons})
    qt_add_resources(${target} ui_style PREFIX "/qt/qml/WpeStyle" BASE ${app}/style FILES ${style})
    qt_add_resources(${target} native_canvas PREFIX "/shared" BASE ${CMAKE_SOURCE_DIR}/src/shared FILES ${WPE_SHARED_QML})
endfunction()
wpe_add_ui_resources(wpe-linux)

target_compile_definitions(wpe-linux PRIVATE PROJECT_VERSION="${PROJECT_VERSION}")
target_link_libraries(wpe-linux PRIVATE wpecore Qt6::Widgets Qt6::Quick Qt6::QuickControls2 Qt6::Qml Qt6::DBus Qt6::Network)
target_compile_options(wpe-linux PRIVATE -Wall -Wextra)
install(TARGETS wpe-linux DESTINATION ${CMAKE_INSTALL_BINDIR})

target_link_libraries(wpe-linux PRIVATE Qt6::Multimedia)

wpe_add_space_shaders(wpe-linux)
