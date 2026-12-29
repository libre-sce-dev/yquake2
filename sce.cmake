# Included by Yamagi Quake II's CMakeLists.txt (CMAKE_PROJECT_INCLUDE), which is
# built without changes.

# SDL has main(), which calls the one in sce_main.c, which calls the game's own.
# Packages run as root, which the game refuses to: it gets another user ID from
# sce_main.c
set_source_files_properties(src/backends/unix/main.c PROPERTIES COMPILE_DEFINITIONS
    "main=quake2_main;getuid=quake2_getuid;geteuid=quake2_getuid")

# The working directory is also in sce_main.c, for the savegames
set_source_files_properties(src/backends/unix/system.c PROPERTIES COMPILE_DEFINITIONS
    "chdir=quake2_chdir;getcwd=quake2_getcwd")

# The demo's game data, which comes after that of add-on content
set(SYSTEMWIDE_SUPPORT ON)
set(SYSTEMDIR /app0/demo)

# The renderers and the games are shared objects, converted to use the C library
# and SDL of the client (--main). They go in the source directory, with the game
# data that build.sh puts there.
function(sce_add_module target path)
    add_dependencies(${target} quake2)
    add_custom_command(TARGET ${target} POST_BUILD
        COMMAND ${ELF2SELF} --main $<TARGET_FILE:quake2> $<TARGET_FILE:${target}>
                ${CMAKE_CURRENT_SOURCE_DIR}/${path}
        VERBATIM)
    add_dependencies(quake2_pkg ${target})
endfunction()

# The savegames need another Q_fopen(), see sce_fopen.c
function(sce_add_game target dir savegame)
    set_source_files_properties(${savegame} PROPERTIES COMPILE_DEFINITIONS "Q_fopen=sce_fopen")
    target_sources(${target} PRIVATE ${CMAKE_CURRENT_FUNCTION_LIST_DIR}/sce_fopen.c)
    sce_add_module(${target} ${dir}/game.so)
endfunction()

function(sce_add_pkg)
    target_sources(quake2 PRIVATE ${CMAKE_CURRENT_FUNCTION_LIST_DIR}/sce_main.c)
    target_link_libraries(quake2 SceAppContent)
    set_target_properties(q2ded PROPERTIES EXCLUDE_FROM_ALL TRUE)

    find_package(PkgConfig REQUIRED)
    pkg_check_modules(EGL REQUIRED egl)

    set(package quake2
        TITLE "Yamagi Quake II"
        DOWNLOAD_DATA_SIZE 512
        ASSETS ref_gl3.so ref_gles3.so baseq2 xatrix rogue demo sce_sys
        MODULES libEGL.so.1 libGLESv2.so.2 libgallium-${EGL_VERSION}.so
                libvulkan.so.1
    )
    if(ORBIS)
        orbis_add_pkg(${package}
            TITLE_ID YQII00001
            CONTENT_ID IV0000-YQII00001_00-YAMAGIQUAKEII000
            VERSION 08.81
            # 0x2 | 0x10000 (7 CPU mode) | 0x800000 (PS4 Pro mode)
            ATTRIBUTE 8454146
        )
    else()
        prospero_add_pkg(${package}
            TITLE_ID YQII50001
            CONTENT_ID IV0000-YQII50001_00-YAMAGIQUAKEII000
            VERSION 08.081.000
        )
    endif()

    sce_add_module(ref_gl3 ref_gl3.so)
    sce_add_module(ref_gles3 ref_gles3.so)
    sce_add_game(game baseq2 src/game/savegame/savegame.c)

    # The mission packs, which build.sh puts in games/
    foreach(name xatrix rogue)
        file(GLOB_RECURSE sources ${CMAKE_CURRENT_SOURCE_DIR}/games/${name}/src/*.c)
        add_library(${name} MODULE ${sources})
        target_link_libraries(${name} m)
        sce_add_game(${name} ${name} games/${name}/src/savegame/savegame.c)
    endforeach()
endfunction()
cmake_language(DEFER CALL sce_add_pkg)
