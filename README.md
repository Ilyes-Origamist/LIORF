# LIORF with Robosense Airy Lidar

## Release Notes
- Performed unit conversion for the acceleration from g to m/s^2.    
- Added `Dockerfile` for easy integration and testing (ROS Noetic).
- Added example consfig file for `rslidar_sdk` node.

## 1. Docker Setup

### 1.1. **Build Docker Image**    
This may take a while installing dependencies. Make sure you have enough space (around 6 GB).
```sh
docker build -t ros_noetic_liorf "https://github.com/Ilyes-Origamist/LIORF.git#RS-Airy"
```

### 1.2. **Create a Docker Container**  
Before running a Docker container, grant necessary access for the local host network for X11:    
```sh
xhost +local:docker
```
The command does not persist after you restart your computer. Use this command instead to make it persistent:
```sh
echo "xhost +local:docker" >> ~/.bashrc
```

Then run the container using this command:
```sh
docker run -it --rm \
  --privileged \
  --net=host \
  --env DISPLAY=$DISPLAY \
  --env QT_X11_NO_MITSHM=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  --name rs_liorf \
  ros_noetic_liorf
```
You can mount a .bag file using the `-v` flag by adding the line:
```sh
  -v /path/to/host/file.bag:/catkin_ws/data.bag \
```

## 2. Launch LIORF 
First, ensure that the parameter `dense_points` is enabled in the `config.yaml` file in `rslidar_sdk`. Refer to `config/rslidar_sdk_cfg.yaml` for an example config file. If using Docker with the provided Dockerfile, this can be skipped. 

The Docker image sets the necessary parameters in `CMakeLists.txt` in the package `rslidar_sdk` (enable IMU data, point cloud message type XYZIRT, transform broadcast enabled). Additionally, the `config.yaml` file is copied from the host. Thus, there is no need to bind mount `rslidar_sdk` when starting a container, ensuring the environment is always the same provided that you are using th right `config.yaml` file.

Open a new terminal:
```sh
docker exec -it rs_liorf /bin/bash
```
Run Robosense node:
```sh
rosrun rslidar_sdk rslidar_sdk_node
```
Or alternatively the ROS bag file:
```sh
rosbag play path/to/your_data_file.bag
```

**Run LIORF**    
```sh
roslaunch liorf rsairy.launch
```

---
## Notes
If not using liorf, try the 6-axis adaptation:    

**Launch LIO-SAM (6-axis IMU Adaptation)**       
```sh
docker run -it --rm \
  --privileged \
  --net=host \
  --env DISPLAY=$DISPLAY \
  --env QT_X11_NO_MITSHM=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v ~/catkin_ws/src/rslidar_sdk:/catkin_ws/src/rslidar_sdk/ \
  -v ~/catkin_ws/src/LIO_SAM_6AXIS:/catkin_ws/src/LIO_SAM_6AXIS \
  -v ~/catkin_ws/src/march19_XYZIRT.bag:/catkin_ws/data.bag:
  --name rs_lio_sam \
  ros_noetic_lio_sam
```

```sh
roslaunch lio_sam_6axis rslidar.launch 
```

Save the map
```sh
# map is in the LIO-SAM-6AXIS/data 
rosservice call /lio_sam_6axis/save_map
```

**With Calibration**   
```sh
docker run -it --rm \
  --privileged \
  --net=host \
  --env DISPLAY=$DISPLAY \
  --env QT_X11_NO_MITSHM=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v ~/catkin_ws/src/rslidar_sdk:/catkin_ws/src/rslidar_sdk/ \
  -v ~/catkin_ws/src/lidar_imu_calib:/catkin_ws/src/lidar_imu_calib \
  --name rs_fast_lio \
  ros_noetic_lio
```

Launch config
```xml
<launch>
    <node pkg="lidar_imu_calib" type="calib_exR_lidar2imu_node" name="calib_exR_lidar2imu_node" output="screen">
        <param name="/lidar_topic" value="/rslidar_points"/>
        <param name="/imu_topic" value="/rslidar_imu_data"/>
        <param name="/bag_file" value="src/robosense_fast_lio/Log/march13_XYZIRT.bag"/>
    </node>
</launch>
```
Launch algorithm
```sh
roslaunch lidar_imu_calib calib_exR_lidar2imu.launch
```


