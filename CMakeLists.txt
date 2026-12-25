cmake_minimum_required(VERSION 3.21)
project(RobloxLuauExtension LANGUAGES C CXX)

include(FetchContent)

# Target the Godot 4.3 GDExtension API for the first compatibility baseline.
set(GODOTCPP_API_VERSION "4.3" CACHE STRING "Godot GDExtension API version" FORCE)
set(GODOTCPP_TARGET "template_debug" CACHE STRING "godot-cpp build target" FORCE)
set(GODOTCPP_DISABLE_EXCEPTIONS OFF CACHE BOOL "Luau uses C++ exceptions internally" FORCE)
set(GODOTCPP_ENABLE_TESTING OFF CACHE BOOL "Do not build godot-cpp tests" FORCE)

set(LUAU_BUILD_CLI OFF CACHE BOOL "Do not build Luau command line tools" FORCE)
set(LUAU_BUILD_TESTS OFF CACHE BOOL "Do not build Luau's test suite" FORCE)
set(LUAU_BUILD_WEB OFF CACHE BOOL "Do not build Luau web targets" FORCE)

FetchContent_Declare(
    godot-cpp
    GIT_REPOSITORY https://github.com/godotengine/godot-cpp.git
    GIT_TAG godot-4.3-stable
    GIT_SHALLOW TRUE
)
FetchContent_Declare(
    Luau
    GIT_REPOSITORY https://github.com/luau-lang/luau.git
    GIT_TAG master
    GIT_SHALLOW TRUE
)

FetchContent_MakeAvailable(godot-cpp Luau)

add_library(roblox_luau SHARED
    native/luau_runtime.cpp
    native/register_types.cpp
)

target_compile_features(roblox_luau PRIVATE cxx_std_17)
target_link_libraries(roblox_luau PRIVATE
    godot-cpp
    Luau.Compiler
    Luau.VM
)

set_target_properties(roblox_luau PROPERTIES
    OUTPUT_NAME "roblox_luau"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_SOURCE_DIR}/native/bin"
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_SOURCE_DIR}/native/bin"
)

if(APPLE)
    set_target_properties(roblox_luau PROPERTIES SUFFIX ".dylib")
endif()
