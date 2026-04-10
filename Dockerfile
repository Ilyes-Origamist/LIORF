# --- Dockerfile for running LIORF (LIO-SAM Variant) with Robosense Airy LiDAR on ROS Noetic ---

# Use ROS Noetic
FROM osrf/ros:noetic-desktop-full

# Set environment variables for the build system
ENV ROS_DISTRO=noetic
ENV ROS_VERSION=1

SHELL ["/bin/bash", "-c"]

# 1. Install System Dependencies & Math Libraries for LIORF
# Install C++ Dependencies
RUN apt-get update && apt-get install --no-install-recommends -y \
    # --- add these two ---
    git \
    software-properties-common \
    # --- your existing deps ---
    # for rslidar_sdk
    libpcap-dev \
    libblosc-dev \
    libboost-iostreams-dev \
    libboost-numpy-dev \
    libboost-python-dev \
    libboost-system-dev \
    libeigen3-dev \
    libtbb-dev \
    libgflags-dev \
    libgl1-mesa-glx \
    libgoogle-glog-dev \
    protobuf-compiler \
    python3-catkin-tools \
    && rm -rf /var/lib/apt/lists/*

# Install gtsam
RUN add-apt-repository ppa:borglab/gtsam-release-4.0 \
    && apt-get update \
    && apt-get install -y libgtsam-dev libgtsam-unstable-dev libgeographic-dev \
    && rm -rf /var/lib/apt/lists/*

# 2. Create Workspace
RUN mkdir -p /catkin_ws/src
WORKDIR /catkin_ws/src

# 3. Clone LIORF (LIO-SAM Variant) with submodules
RUN git clone --branch RS-Airy https://github.com/Ilyes-Origamist/LIORF.git && \
    cd LIORF && \
    git submodule update --init --recursive
# RUN git clone https://github.com/YJZLuckyBoy/liorf.git

# 4. Clone RoboSense SDK with submodules
RUN git clone https://github.com/RoboSense-LiDAR/rslidar_sdk.git && \
    cd rslidar_sdk && \
    git submodule init && \
    git submodule update

# 5. Configure SDK using your CMakeLists logic
# Patch CMakeLists.txt compile flags (enable transform, IMU data and set message type)
RUN cd rslidar_sdk && \
    sed -i 's/option(ENABLE_TRANSFORM "Enable transform functions" OFF)/option(ENABLE_TRANSFORM "Enable transform functions" ON)/g' CMakeLists.txt && \
    sed -i 's/option(ENABLE_IMU_DATA_PARSE           "Enable imu data parse" OFF)/option(ENABLE_IMU_DATA_PARSE "Enable imu data parse" ON)/g' CMakeLists.txt && \
    sed -i 's/set(POINT_TYPE XYZI)/set(POINT_TYPE XYZIRT)/g' CMakeLists.txt

# 6. Get the updated config file inside '/config' (lidar type, min and max range, dense point enabled)
RUN wget -O /catkin_ws/src/rslidar_sdk/config/config.yaml \
    https://raw.githubusercontent.com/Ilyes-Origamist/LIORF/RS-Airy/config/rslidar_sdk_cfg.yaml

# OR MOUNT THE WHOLE DIRECTORY IN THE DOCKER RUN COMMAND 
# (THIS WILL OVERWRITE THE DIRECTORY BUT NEED TO COMPILE INSIDE THE DOCKER CONTAINER):
# docker run -v ~/catkin_ws/src/rslidar_sdk:/catkin_ws/src/rslidar_sdk/ rs_liorf

# 7. Build Workspace
WORKDIR /catkin_ws
RUN source /opt/ros/noetic/setup.bash && \
    catkin_make -DCMAKE_BUILD_TYPE=Release

# 8. Finalize Environment
RUN echo "source /opt/ros/noetic/setup.bash" >> ~/.bashrc && \
    echo "source /catkin_ws/devel/setup.bash" >> ~/.bashrc

ENTRYPOINT ["/ros_entrypoint.sh"]
CMD ["bash"]
