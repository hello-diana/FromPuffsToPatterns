# PuffPacket SOC Application

This application is designed for the PuffPacket SOC, utilizing the Anna B112 module, which is based on the nRF52832 SOC. The code is configured using the nRF52832 MDK and operates on the nRF SDK version 2.6.1. It is compatible with the PuffPacket V3/V4 hardware (note: it does not include IMU power off and reading functions for V4).

## Features

- **ADC Reading**: Reads the current signal using an ADC with a resolution of 12 bits.
- **Touch Sensor**: Reads the touch signal digitally.
- **ADC Conversion**: Converts the ADC value into millivolts.
- **Signal Detection**: The firmware detects the start and end of a signal, sending `1` when a signal is detected and `0` when the signal ends.
- **BLE Transmission**: Data is sent at a rate of 50 Hz (configurable in the code).
- **Power Management**: The device enters sleep mode after 30 seconds of inactivity from both the touch sensor and signal detection to save power. If the touch sensor is active but no signal is detected, the system checks every 1.5 seconds but does not go off.

## Data Packet Structure

The device sends data packets over BLE under the name "PUFF PACKET". The data packet consists of 1 bit:
- `1` indicates start of the puff signal.
- `0` indicates end of the puff signal.

## Configuration

1. Ensure you have the nRF SDK version 2.6.1 installed.
2. Configure your development environment for the nRF52832 MDK (enable ADC in the generated .dts file if an error appears).
3. Compile and flash the code onto the PuffPacket V3/V4 hardware.

## Usage

1. Power on the device.
2. The device will start reading the current signal and touch sensor data.
3. Data packets will be sent over BLE.
4. Use a BLE receiver to capture and process the data packets.

## Contribution

Contributions are welcome! Please follow these steps:
1. Fork the repository.
2. Create a new branch (`git checkout -b feature-branch`).
3. Make your changes.
4. Commit your changes (`git commit -m 'Add some feature'`).
5. Push to the branch (`git push origin feature-branch`).
6. Open a pull request.
