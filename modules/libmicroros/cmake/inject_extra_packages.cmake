# Inject extra ROS 2 message packages into the libmicroros colcon
# workspace so rosidl generates C bindings for them as part of the
# libmicroros.a build. Invoked in script mode (`cmake -P`) with
# LIBMICROROS_DIR and EXTRA_PACKAGES_DIR set on the command line; runs
# once at configure time (so the packages are visible to the package
# enumeration) and again before every libmicroros build step.
#
# The step is idempotent: it brings `micro_ros_src/src/<pkg>` in line
# with `${EXTRA_PACKAGES_DIR}/<pkg>` and invalidates the cached
# libmicroros artefacts when the embedded copy is stale, so the next
# `make -f libmicroros.mk` invocation will colcon-rebuild with the
# fresh sources. .msg file edits are picked up automatically via
# modification-time comparison against libmicroros.a.

if(NOT DEFINED LIBMICROROS_DIR)
    message(FATAL_ERROR "LIBMICROROS_DIR is not set")
endif()

if(NOT DEFINED EXTRA_PACKAGES_DIR)
    message(FATAL_ERROR "EXTRA_PACKAGES_DIR is not set")
endif()

set(_src_workspace ${LIBMICROROS_DIR}/micro_ros_src/src)
set(_libmicroros_a ${LIBMICROROS_DIR}/libmicroros.a)
set(_include_dir ${LIBMICROROS_DIR}/include)
set(_install_dir ${LIBMICROROS_DIR}/micro_ros_src/install)

# Trigger the upstream clone step if it has never run. The
# micro_ros_src/src target clones every ROS 2 package that libmicroros
# needs; that directory must exist before extra packages can be
# dropped into it.
if(NOT EXISTS ${_src_workspace})
    execute_process(
            COMMAND make -f libmicroros.mk micro_ros_src/src
            WORKING_DIRECTORY ${LIBMICROROS_DIR}
            COMMAND_ERROR_IS_FATAL ANY
    )
endif()

# Enumerate candidate packages (each first-level dir under
# EXTRA_PACKAGES_DIR is one ROS 2 package).
file(GLOB _pkg_paths RELATIVE ${EXTRA_PACKAGES_DIR} ${EXTRA_PACKAGES_DIR}/*)

set(_rebuild_needed FALSE)

foreach(_pkg ${_pkg_paths})
    set(_pkg_src ${EXTRA_PACKAGES_DIR}/${_pkg})

    if(NOT IS_DIRECTORY ${_pkg_src})
        continue()
    endif()

    file(COPY ${_pkg_src} DESTINATION ${_src_workspace})

    # Stale libmicroros.a: either the rosidl-generated header tree is
    # absent for this package, or the source is newer than the cached
    # archive.
    if(NOT EXISTS ${_include_dir}/${_pkg})
        set(_rebuild_needed TRUE)
    elseif(EXISTS ${_libmicroros_a})
        file(GLOB_RECURSE _pkg_files ${_pkg_src}/*)
        foreach(_f ${_pkg_files})
            if(${_f} IS_NEWER_THAN ${_libmicroros_a})
                set(_rebuild_needed TRUE)
                break()
            endif()
        endforeach()
    endif()
endforeach()

if(_rebuild_needed)
    message(STATUS
            "[libmicroros] extra packages stale - invalidating "
            "libmicroros.a to force colcon rebuild")
    file(REMOVE ${_libmicroros_a})
    file(REMOVE_RECURSE ${_include_dir})
    file(REMOVE_RECURSE ${_install_dir})
endif()
