UROS_DIR = $(COMPONENT_PATH)/micro_ros_src
DEBUG ?= 0

# MinSizeRel keeps the client library at -Os like the rest of the
# image; Release's -O3 would override the Zephyr-provided flags and
# cost tens of KB of flash.
ifeq ($(DEBUG), 1)
	BUILD_TYPE = Debug
else
	BUILD_TYPE = MinSizeRel
endif

CFLAGS_INTERNAL := $(X_CFLAGS)
CXXFLAGS_INTERNAL := $(X_CXXFLAGS)

CFLAGS_INTERNAL := -c -I$(COMPONENT_PATH)/compat_include -I$(PROJECT_BINARY_DIR)/include/generated $(CFLAGS_INTERNAL)
CXXFLAGS_INTERNAL := -c -I$(COMPONENT_PATH)/compat_include -I$(PROJECT_BINARY_DIR)/include/generated $(CXXFLAGS_INTERNAL)

all: $(COMPONENT_PATH)/libmicroros.a

clean:
	rm -rf $(COMPONENT_PATH)/libmicroros.a; \
	rm -rf $(COMPONENT_PATH)/include; \
	rm -rf $(COMPONENT_PATH)/zephyr_toolchain.cmake; \
	rm -rf $(COMPONENT_PATH)/micro_ros_dev; \
	rm -rf $(COMPONENT_PATH)/micro_ros_src;

ZEPHYR_CONF_FILE := $(PROJECT_BINARY_DIR)/.config

get_package_names: $(COMPONENT_PATH)/micro_ros_src/src
	@cd $(COMPONENT_PATH)/micro_ros_src/src; \
	colcon list | awk '{print $$1}' | awk -v d=";" '{s=(NR==1?s:s d)$$0}END{print s}'

configure_colcon_meta: $(COMPONENT_PATH)/colcon.meta $(COMPONENT_PATH)/micro_ros_src/src
	. $(COMPONENT_PATH)/utils.sh; \
	cp $(COMPONENT_PATH)/colcon.meta $(COMPONENT_PATH)/configured_colcon.meta; \
	ZEPHYR_CONF_FILE=$(ZEPHYR_CONF_FILE); \
	update_meta_from_zephyr_config "CONFIG_MICROROS_NODES" "rmw_microxrcedds" "RMW_UXRCE_MAX_NODES"; \
	update_meta_from_zephyr_config "CONFIG_MICROROS_PUBLISHERS" "rmw_microxrcedds" "RMW_UXRCE_MAX_PUBLISHERS"; \
	update_meta_from_zephyr_config "CONFIG_MICROROS_SUBSCRIBERS" "rmw_microxrcedds" "RMW_UXRCE_MAX_SUBSCRIPTIONS"; \
	update_meta_from_zephyr_config "CONFIG_MICROROS_CLIENTS" "rmw_microxrcedds" "RMW_UXRCE_MAX_CLIENTS"; \
	update_meta_from_zephyr_config "CONFIG_MICROROS_SERVERS" "rmw_microxrcedds" "RMW_UXRCE_MAX_SERVICES"; \
	update_meta_from_zephyr_config "CONFIG_MICROROS_RMW_HISTORIC" "rmw_microxrcedds" "RMW_UXRCE_MAX_HISTORY"; \
	update_meta_from_zephyr_config "CONFIG_MICROROS_XRCE_DDS_HISTORIC" "rmw_microxrcedds" "RMW_UXRCE_STREAM_HISTORY"; \
	update_meta_from_zephyr_config "CONFIG_MICROROS_XRCE_DDS_MTU" "microxrcedds_client" "UCLIENT_CUSTOM_TRANSPORT_MTU"; \
	update_meta "microxrcedds_client" "UCLIENT_PROFILE_SERIAL=OFF"; \
	update_meta "microxrcedds_client" "UCLIENT_PROFILE_UDP=OFF"; \
	update_meta "microxrcedds_client" "UCLIENT_PROFILE_TCP=OFF"; \
	update_meta "microxrcedds_client" "UCLIENT_PROFILE_CUSTOM_TRANSPORT=ON"; \
	update_meta "microxrcedds_client" "UCLIENT_PROFILE_STREAM_FRAMING=ON"; \
	update_meta "rmw_microxrcedds" "RMW_UXRCE_TRANSPORT=custom";


configure_toolchain: $(COMPONENT_PATH)/zephyr_toolchain.cmake.in
	rm -f $(COMPONENT_PATH)/zephyr_toolchain.cmake; \
	cat $(COMPONENT_PATH)/zephyr_toolchain.cmake.in | \
		sed "s/@CMAKE_C_COMPILER@/$(subst /,\/,$(X_CC))/g" | \
		sed "s/@CMAKE_CXX_COMPILER@/$(subst /,\/,$(X_CXX))/g" | \
		sed "s/@CMAKE_SYSROOT@/$(subst /,\/,$(COMPONENT_PATH))/g" | \
		sed "s/@CFLAGS@/$(subst /,\/,$(CFLAGS_INTERNAL))/g" | \
		sed "s/@CXXFLAGS@/$(subst /,\/,$(CXXFLAGS_INTERNAL))/g" \
		> $(COMPONENT_PATH)/zephyr_toolchain.cmake

# Every clone below is pinned to a known-good commit: the upstream
# branches move, and an unpinned clone makes libmicroros.a
# unreproducible across checkouts of the same module revision.
$(COMPONENT_PATH)/micro_ros_dev/install:
	rm -rf micro_ros_dev; \
	mkdir micro_ros_dev; cd micro_ros_dev; \
	git clone -b jazzy https://github.com/ament/ament_cmake src/ament_cmake && git -C src/ament_cmake checkout -q 5741cff5b9f83253bf3521bd8f44108fde3504ad; \
	git clone -b jazzy https://github.com/ament/ament_lint src/ament_lint && git -C src/ament_lint checkout -q 9121ac787058642730206a52daba614f9c86b0fb; \
	git clone -b jazzy https://github.com/ament/ament_package src/ament_package && git -C src/ament_package checkout -q ee3c5eda4fbc4df2c7a135d0ac1385e4a53fa0ee; \
	git clone -b jazzy https://github.com/ament/googletest src/googletest && git -C src/googletest checkout -q 449327bfc17e58db5ce53955b8e250427909a1c8; \
	git clone -b jazzy https://github.com/ros2/ament_cmake_ros src/ament_cmake_ros && git -C src/ament_cmake_ros checkout -q 4656ed1c514fa12503a0c01d33fd13d406a5fb74; \
	git clone -b jazzy https://github.com/ament/ament_index src/ament_index && git -C src/ament_index checkout -q e4cedf60ad57404e597fefcc0209169c11976fb1; \
	colcon build --cmake-args -DBUILD_TESTING=OFF;

$(COMPONENT_PATH)/micro_ros_src/src:
	@rm -rf micro_ros_src; \
	mkdir micro_ros_src; cd micro_ros_src; \
	git clone -b ros2 https://github.com/eProsima/micro-CDR src/micro-CDR && git -C src/micro-CDR checkout -q ed4fd513a24a53b93d548d342cb7aa0a18716f04; \
	git clone -b ros2 https://github.com/eProsima/Micro-XRCE-DDS-Client src/Micro-XRCE-DDS-Client && git -C src/Micro-XRCE-DDS-Client checkout -q 83f129a80770a09aac9e823896ecbf6a0eddf0fc; \
	git clone -b jazzy https://github.com/micro-ROS/rcl src/rcl && git -C src/rcl checkout -q 101c8f459a384aba727e284965166d436571adb7; \
	git clone -b jazzy https://github.com/ros2/rclc src/rclc && git -C src/rclc checkout -q 45ef3de567588652c7f05017a91ea29921dd6862; \
	git clone -b jazzy https://github.com/micro-ROS/rcutils src/rcutils && git -C src/rcutils checkout -q 4584427a1f1283bbafbccadd5b63ffa320af623a; \
	git clone -b jazzy https://github.com/micro-ROS/micro_ros_msgs src/micro_ros_msgs && git -C src/micro_ros_msgs checkout -q e65ab21bd0733ebff2af6317d573cc584efa5893; \
	git clone -b jazzy https://github.com/micro-ROS/rmw-microxrcedds src/rmw-microxrcedds && git -C src/rmw-microxrcedds checkout -q a698d4e9fc7f6780c44cc900a279d3f2d0c90856; \
	git clone -b jazzy-redbrain https://github.com/aliensense/rosidl_typesupport src/rosidl_typesupport && git -C src/rosidl_typesupport checkout -q 388856c2947281e080ce9afcaa1afafab8076766; \
	git clone -b jazzy https://github.com/micro-ROS/rosidl_typesupport_microxrcedds src/rosidl_typesupport_microxrcedds && git -C src/rosidl_typesupport_microxrcedds checkout -q 9672e11175e616bc3fb7449288d0868ab36419bf; \
	git clone -b jazzy https://github.com/ros2/rosidl src/rosidl && git -C src/rosidl checkout -q 59c1cefa98edfb764fbeb09704d7f5e48a7af0c1; \
	git clone -b jazzy https://github.com/ros2/rosidl_dynamic_typesupport src/rosidl_dynamic_typesupport && git -C src/rosidl_dynamic_typesupport checkout -q cb8c54d12c678daa70410bb0626ed8626f561e45; \
	git clone -b jazzy https://github.com/ros2/rmw src/rmw && git -C src/rmw checkout -q 9f42ff0f18c8c4fd2a84a7c27d11ec8371e968ea; \
	git clone -b jazzy https://github.com/ros2/rcl_interfaces src/rcl_interfaces && git -C src/rcl_interfaces checkout -q 9f18f76bc20d1a27cb5269da7109eab533dc06b4; \
	git clone -b jazzy https://github.com/ros2/rosidl_defaults src/rosidl_defaults && git -C src/rosidl_defaults checkout -q 95834cca83ee0d3d783bb68e4932cffd6673274c; \
	git clone -b jazzy https://github.com/ros2/unique_identifier_msgs src/unique_identifier_msgs && git -C src/unique_identifier_msgs checkout -q 51ec3931400feba6cc0ef0ebd045b5866f63fdd1; \
	git clone -b jazzy https://github.com/ros2/common_interfaces src/common_interfaces && git -C src/common_interfaces checkout -q 81e2f6baa6eb9ac734d4c174dfd231b54d5fa1ef; \
	git clone -b jazzy https://github.com/ros2/test_interface_files src/test_interface_files && git -C src/test_interface_files checkout -q 21bb632b8d61ccaff4730d760f806b67132c3e4b; \
	git clone -b jazzy https://github.com/ros2/rmw_implementation src/rmw_implementation && git -C src/rmw_implementation checkout -q 23fe893a860545da06ec98d0a22fdc8554d5c0ac; \
	git clone -b jazzy https://github.com/ros2/rcl_logging src/rcl_logging && git -C src/rcl_logging checkout -q 727920c2592be6deb6983f0fe1b57cbc929cbb70; \
	git clone -b jazzy https://github.com/ros2/ros2_tracing src/ros2_tracing && git -C src/ros2_tracing checkout -q 00f7331e33886372957e88466e224c9c9f514a8c; \
	git clone -b jazzy https://github.com/micro-ROS/micro_ros_utilities src/micro_ros_utilities && git -C src/micro_ros_utilities checkout -q 097bde134ded13eb142bf89a49804b618deedb57; \
	git clone -b jazzy https://github.com/ros2/rosidl_core src/rosidl_core && git -C src/rosidl_core checkout -q c6eb22b0e77cf57b19e9c6ffd114a00749404215; \
	touch src/ros2_tracing/test_tracetools/COLCON_IGNORE; \
	touch src/ros2_tracing/lttngpy/COLCON_IGNORE; \
    touch src/rosidl/rosidl_typesupport_introspection_cpp/COLCON_IGNORE; \
    touch src/rosidl/rosidl_typesupport_introspection_c/COLCON_IGNORE; \
    touch src/rosidl/rosidl_typesupport_introspection_tests/COLCON_IGNORE; \
    touch src/micro_ros_utilities/COLCON_IGNORE; \
    touch src/rclc/rclc_examples/COLCON_IGNORE; \
    touch src/common_interfaces/actionlib_msgs/COLCON_IGNORE; \
	touch src/common_interfaces/std_srvs/COLCON_IGNORE; \
	touch src/rcl/rcl_yaml_param_parser/COLCON_IGNORE; \
    touch src/rcl_logging/rcl_logging_spdlog/COLCON_IGNORE; \
    touch src/rcl_interfaces/test_msgs/COLCON_IGNORE;

$(COMPONENT_PATH)/micro_ros_src/install: configure_colcon_meta configure_toolchain $(COMPONENT_PATH)/micro_ros_dev/install $(COMPONENT_PATH)/micro_ros_src/src
	cd $(UROS_DIR); \
	. ../micro_ros_dev/install/local_setup.sh; \
	colcon build \
		--merge-install \
		--packages-ignore-regex=.*_cpp \
		--metas $(COMPONENT_PATH)/configured_colcon.meta \
		--cmake-args \
		"--no-warn-unused-cli" \
		-DCMAKE_POSITION_INDEPENDENT_CODE:BOOL=OFF \
		-DTHIRDPARTY=ON \
		-DBUILD_SHARED_LIBS=OFF \
		-DBUILD_TESTING=OFF \
		-DCMAKE_BUILD_TYPE=$(BUILD_TYPE) \
		-DCMAKE_TOOLCHAIN_FILE=$(COMPONENT_PATH)/zephyr_toolchain.cmake \
		-DCMAKE_VERBOSE_MAKEFILE=OFF; \

$(COMPONENT_PATH)/libmicroros.a: $(COMPONENT_PATH)/micro_ros_src/install
	mkdir -p $(UROS_DIR)/libmicroros; cd $(UROS_DIR)/libmicroros; \
	for file in $$(find $(UROS_DIR)/install/lib/ -name '*.a'); do \
		folder=$$(echo $$file | sed -E "s/(.+)\/(.+).a/\2/"); \
		mkdir -p $$folder; cd $$folder; $(X_AR) x $$file; \
		for f in *; do \
			mv $$f ../$$folder-$$f; \
		done; \
		cd ..; rm -rf $$folder; \
	done ; \
	$(X_AR) rc libmicroros.a *.obj; cp libmicroros.a $(COMPONENT_PATH); ${X_RANLIB} $(COMPONENT_PATH)/libmicroros.a; \
	cd ..; rm -rf libmicroros; \
	cp -R $(UROS_DIR)/install/include $(COMPONENT_PATH)/include;
