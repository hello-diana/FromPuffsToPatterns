# PuffPacket SOC Application

This application is designed for the PuffPacket SOC, utilizing the Anna B112 module, which is based on the nRF52832 SOC. The code is configured using the nRF52832 MDK and operates on the nRF SDK version 2.6.1. It is compatible with the PuffPacket V5 hardware and includes a custom overlay configuration for the new board.

## Features

The firmware offers multiple operation modes, configurable within the code:

### Operation Modes
1. **IMU Mode** : Transmits IMU data (acceleration on x, y, z; gyroscope on x, y, z) over BLE.
   - **Data Packet Structure**: The IMU data packet is structured as follows:
     - **Accelerometer**:
       - `acc_x`: 16 bits
       - `acc_y`: 16 bits
       - `acc_z`: 16 bits
     - **Gyroscope**:
       - `gyro_x`: 16 bits
       - `gyro_y`: 16 bits
       - `gyro_z`: 16 bits
     - **Total Packet Size**: 96 bits (6 axes, each 16 bits)

2. **MAG Mode**: For MAG readings only, with two sub-options:
   - **RAW Data Mode**:
     - **Option 1 - Combined Magnitude**: Computes the square root of the squared sum across all magnetic axes (x, y, z) after converting them to milliGuass (mG). Useful for debugging.
       - **Data Packet Structure**: 16 bits (single computed value).
     - **Option 2 - All Axis**: Sends raw magnetic data for x, y, and z axes, each represented by 20 bits. This data is not converted to mG.
       - **Data Packet Structure**:
         - `mag_x`: 20 bits
         - `mag_y`: 20 bits
         - `mag_z`: 20 bits
       - **Total Packet Size**: 60 bits

   - **Puff Detection Data Mode**:
     - **Option 1 - Filter-Based Detection**: Utilizes a filter with correlation and deviation thresholding on the y-axis, designed for high reliability in puff detection.
     - **Option 2 - Distance and Deviation Thresholding**: Uses specific thresholds on both x and y axes to detect puff events. This method requires more precise threshold calibration for reliable results.
       - **Data Packet Structure**: Both options return the following:
         - `0`: No puff
         - `1`: Puff start
         - `2`: Puff end
       - **Total Packet Size**: 4 bits

3. **IMU_MAG Mode** : Sends both IMU and Magnetometer (MAG) data over BLE.
   - **Data Packet Structure**: The data packet is structured as follows:
     - **Magnetometer**:
       - `Selected mode`: x bits
     - **Accelerometer**:
       - `acc_x`: 16 bits
       - `acc_y`: 16 bits
       - `acc_z`: 16 bits
     - **Gyroscope**:
       - `gyro_x`: 16 bits
       - `gyro_y`: 16 bits
       - `gyro_z`: 16 bits
     - **Total Packet Size**: x bits + 96 bits (depends on the selected MAG mode)

> **Note:** The transmitted data is in little-endian format and should be converted accordingly when received.

### Additional Features
- **Touch Sensor Data**: The firmware allows for the transmission of touch sensor data (4 bits). This data indicates touch activity, with `1` representing touch detected and `0` indicating no touch. When this feature is active, the least significant 4 bits in any mode will represent the touch activity value.


### Power Management
  - **MAG Mode**: Enters sleep mode if no puff or touch input is detected for 30 seconds, reactivating upon touch.
  - **Puff Detection Mode**: Combines touch and puff detection for inactivity checks.

## Configuration

1. **SDK and MDK**: Install nRF SDK version 2.6.1 and set up the nRF52832 MDK. Enable ADC/I2C in the `.dts` configuration file if needed.
2. **Compilation and Flashing**: Compile and flash the code to PuffPacket hardware (V3, V4, or V5).

## Usage

1. Power on the device.
2. Select the desired mode in the code.
3. The device begins data acquisition based on the selected mode, transmitting over BLE.
4. Use a BLE receiver to capture and process the data packets.

## Contribution

Contributions are welcome! To contribute:
1. Fork the repository.
2. Create a new branch (`git checkout -b feature-branch`).
3. Make and test your changes.
4. Commit (`git commit -m 'Add feature'`).
5. Push to the branch (`git push origin feature-branch`).
6. Open a pull request.
