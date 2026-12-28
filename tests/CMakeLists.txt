# SPDX-License-Identifier: GPL-3.0-or-later
qt_add_executable(test_environment test_environment.cpp)
target_link_libraries(test_environment PRIVATE wpecore Qt6::Test)
add_test(NAME environment COMMAND test_environment)

qt_add_executable(test_library test_library.cpp)
target_link_libraries(test_library PRIVATE wpecore Qt6::Test)
add_test(NAME library COMMAND test_library)

qt_add_executable(test_native test_native.cpp)
target_link_libraries(test_native PRIVATE wpecore Qt6::Test)
target_compile_definitions(test_native PRIVATE SOURCE_ROOT="${CMAKE_SOURCE_DIR}")
add_test(NAME native COMMAND test_native)

foreach(name creator app)
    qt_add_executable(test_${name} test_${name}.cpp ../src/app/appcontroller.cpp ../src/app/models.cpp)
    target_include_directories(test_${name} PRIVATE ../src/app)
    target_compile_definitions(test_${name} PRIVATE SOURCE_ROOT="${CMAKE_SOURCE_DIR}")
    wpe_add_ui_resources(test_${name})
    wpe_add_space_shaders(test_${name})
    target_link_libraries(test_${name} PRIVATE wpecore Qt6::Test Qt6::Widgets Qt6::Quick Qt6::QuickControls2 Qt6::Multimedia)
    add_test(NAME ${name} COMMAND test_${name})
endforeach()

qt_add_executable(test_widgets test_widgets.cpp)
target_link_libraries(test_widgets PRIVATE wpecore Qt6::Test)
add_test(NAME widgets COMMAND test_widgets)

qt_add_executable(test_widget_dbus test_widget_dbus.cpp)
target_link_libraries(test_widget_dbus PRIVATE wpecore Qt6::Test)
find_program(DBUS_RUN_SESSION dbus-run-session REQUIRED)
add_test(NAME widget_dbus COMMAND ${DBUS_RUN_SESSION} -- $<TARGET_FILE:test_widget_dbus>)

qt_add_executable(test_elements test_elements.cpp)
target_link_libraries(test_elements PRIVATE wpecore Qt6::Test)
add_test(NAME elements COMMAND test_elements)

find_package(Python3 COMPONENTS Interpreter)
if(Python3_Interpreter_FOUND)
    add_test(NAME catalog COMMAND ${Python3_EXECUTABLE} -B ${CMAKE_CURRENT_SOURCE_DIR}/test_catalog.py)
endif()
