# SPDX-License-Identifier: GPL-2.0-or-later
cmake_minimum_required(VERSION 3.21)
project(city_evolution_godot LANGUAGES C CXX)

include(FetchContent)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_CXX_VISIBILITY_PRESET hidden)
set(CMAKE_C_VISIBILITY_PRESET hidden)
set(CMAKE_VISIBILITY_INLINES_HIDDEN ON)

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
foreach(feature FTP HTTP ICONV LZMA MODULES PYTHON TESTS THREADS PROGRAMS)
  set(LIBXML2_WITH_${feature} OFF CACHE BOOL "" FORCE)
endforeach()
FetchContent_Declare(libxml2
  URL https://codeload.github.com/GNOME/libxml2/tar.gz/refs/tags/v2.14.6
  DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
FetchContent_MakeAvailable(libxml2)
if(WIN32)
  set(ZLIB_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
  # zlib 1.3.1 predates CMake 4. Keep the setting scoped to this dependency.
  set(CMAKE_POLICY_VERSION_MINIMUM 3.5)
  FetchContent_Declare(zlib
    URL https://codeload.github.com/madler/zlib/tar.gz/refs/tags/v1.3.1
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
  FetchContent_MakeAvailable(zlib)
  unset(CMAKE_POLICY_VERSION_MINIMUM)
  target_include_directories(zlibstatic INTERFACE "${zlib_SOURCE_DIR}" "${zlib_BINARY_DIR}")
  add_library(ZLIB::ZLIB ALIAS zlibstatic)
else()
  find_package(ZLIB REQUIRED)
endif()

add_subdirectory(third_party)
file(GLOB CITY_CORE CONFIGURE_DEPENDS lincity/*.cpp lincity/modules/*.cpp)
add_library(city_core STATIC ${CITY_CORE} util/xmlutil.cpp util/randutil.cpp headless_adapters.cpp)
target_include_directories(city_core PUBLIC . PRIVATE util lincity)
target_link_libraries(city_core PUBLIC LibXml++-5.0::LibXml++-5.0 LibXml2::LibXml2 ZLIB::ZLIB fmt::fmt)
if(UNIX)
  target_compile_definitions(city_core PRIVATE UNIX)
elseif(WIN32)
  target_compile_definitions(city_core PRIVATE WIN32)
endif()

add_library(city_bridge SHARED city_bridge.cpp)
target_link_libraries(city_bridge PRIVATE city_core)
set_target_properties(city_bridge PROPERTIES
  PREFIX ""
  LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/../game/bin"
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/../game/bin")
set_target_properties(city_bridge PROPERTIES RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_SOURCE_DIR}/../game/bin")
if(WIN32 AND MINGW)
  target_link_options(city_bridge PRIVATE -static -static-libgcc -static-libstdc++)
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
  target_link_options(city_bridge PRIVATE -Wl,--exclude-libs,ALL)
endif()

# Regression: construct every catalogue group with valid prerequisites and tick
# the same core used by the GDExtension.
add_executable(catalogue_smoke tests/catalogue_smoke.cpp)
target_link_libraries(catalogue_smoke PRIVATE city_core)
if(WIN32 AND MINGW)
  target_link_options(catalogue_smoke PRIVATE -static -static-libgcc -static-libstdc++)
endif()

add_executable(preview39_hotfix1 tests/preview39_hotfix1.cpp)
target_link_libraries(preview39_hotfix1 PRIVATE city_core)
if(WIN32 AND MINGW)
  target_link_options(preview39_hotfix1 PRIVATE -static -static-libgcc -static-libstdc++)
endif()

add_executable(preview40 tests/preview40.cpp)
target_link_libraries(preview40 PRIVATE city_core)
if(WIN32 AND MINGW)
  target_link_options(preview40 PRIVATE -static -static-libgcc -static-libstdc++)
endif()

add_executable(preview40_hotfix1 tests/preview40_hotfix1.cpp)
target_link_libraries(preview40_hotfix1 PRIVATE city_core)
if(WIN32 AND MINGW)
  target_link_options(preview40_hotfix1 PRIVATE -static -static-libgcc -static-libstdc++)
endif()

add_executable(preview41_terrain_integration tests/preview41_terrain_integration.cpp)
target_link_libraries(preview41_terrain_integration PRIVATE city_core)
if(WIN32 AND MINGW)
  target_link_options(preview41_terrain_integration PRIVATE -static -static-libgcc -static-libstdc++)
endif()

add_executable(transit_integration tests/transit_integration.cpp)
target_link_libraries(transit_integration PRIVATE city_core)
if(WIN32 AND MINGW)
  target_link_options(transit_integration PRIVATE -static -static-libgcc -static-libstdc++)
endif()

# Keep native regression targets identical on Linux and Windows.
enable_testing()
add_executable(preview41_hotfix2 tests/preview41_hotfix2.cpp)
target_link_libraries(preview41_hotfix2 PRIVATE city_core)
if(WIN32 AND MINGW)
  target_link_options(preview41_hotfix2 PRIVATE -static -static-libgcc -static-libstdc++)
endif()
foreach(suite catalogue_smoke preview39_hotfix1 preview40 preview40_hotfix1 preview41_terrain_integration transit_integration preview41_hotfix2)
  add_test(NAME ${suite} COMMAND ${suite})
endforeach()
