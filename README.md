# PuffPacket SOC Application

This application is designed for the PuffPacket SOC, utilizing the Anna B112 module, which is based on the nRF52832 SOC. The code is configured using the nRF52832 MDK and operates on the nRF SDK version 2.6.1. It is compatible with the PuffPacket V3/V4 hardware (note: it does not include IMU power off and reading functions for V4).

## Features

- **ADC Reading**: Reads the current signal using an ADC with a resolution of 12 bits.
- **Touch Sensor**: Reads the touch signal digitally.
- **ADC Conversion**: Converts the ADC value into millivolts.
- **Data Packet**: Combines converted ADC data (in millivolts) and touch sensor data into a 16-bit packet and transmits it over BLE.
- **BLE Transmission**: Data is sent at a rate of 50 Hz (configurable in the code).
- **Power Management**: The device enters sleep mode after 30 seconds of inactivity from the touch sensor to save power and wakes up when the touch sensor is activated.

## Data Packet Structure

The device sends data packets over BLE under the name "PUFF PACKET". The data packet consists of 16 bits:
- The first 15 bits represent the signal from the current sensor (in millivolts).
- The last bit indicates touch sensor activity.

## Data Transmission

### If received in hex form:
- The second 8 bits are followed by the first 8 bits in the packet when transferred.
- Upon receiving, the data should be rearranged to its correct order.
- The last bit (LSB) shows the touch sensor activity and should be separated from the first 15 bits.

### If received in unsigned little-endian form:
- The first 15 bits represent the signal from the current sensor (in millivolts).
- The last bit indicates touch sensor activity.


## Converting ADC Value to Voltage

The ADC gives values in 2's complement form. Once converted to a 16-bit binary and then to a decimal number, the ADC value can be converted to millivolts using the following formula.

Voltage = ADC_Value * Vref * 1000 / 2^(Resolution of adc) * Gain

Where:
- **ADC_Value**: The decimal value of the ADC reading.
- **Vref**: Reference voltage (can be VDD (1.7V - 3.3V) or V internal (0.6V)). We used the internal reference (0.6V) to ensure ADC readings are unaffected by VDD changes.
- **Resolution**: ADC resolution (12 bits).
- **Gain**: Gain on the ADC read. We used a gain of 1/6.

A gain of 1/6 and Vref of 0.6V gives a range of 0 - 3.6V for ADC reads without any concern of voltage drop at VDD.

- **ADC Resolution**: Configurable but should not exceed 14 bits (only 15 bits available).
- **BLE Transmission Rate**: Default is 50 Hz, can be changed in the code.

## Configuration

1. Ensure you have the nRF SDK version 2.6.1 installed.
2. Configure your development environment for the nRF52832 MDK (enable ADC in the generated .dts file if an error appears).
3. Compile and flash the code onto the PuffPacket V3 hardware.

## Usage

1. Power on the device.
2. The device will start reading the current signal and touch sensor data.
3. Data packets will be sent over BLE at the configured rate.
4. Use a BLE receiver to capture and process the data packets.

## Contribution

Contributions are welcome! Please follow these steps:
1. Fork the repository.
2. Create a new branch (`git checkout -b feature-branch`).
3. Make your changes.
4. Commit your changes (`git commit -m 'Add some feature'`).
5. Push to the branch (`git push origin feature-branch`).
6. Open a pull request.
