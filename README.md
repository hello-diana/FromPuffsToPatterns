# PuffPacket SOC Application

This application is designed for the PuffPacket SOC, utilizing the Anna B112 module, which is based on the nRF52832 SOC. The code is configured using the nRF52832 MDK and operates on the nRF SDK version 2.6.1. It is compatible with the PuffPacket V3 hardware.

## Features

- **ADC Reading**: Reads the current signal using an ADC with a resolution of 14 bits.
- **Touch Sensor**: Reads the touch signal digitally.
- **Data Packet**: Combines ADC and touch sensor data into a 16-bit packet and transmits it over BLE.
- **BLE Transmission**: Data is sent at a rate of 10 Hz (configurable in the code).
- **Power Management**: The device enters sleep mode after 30 seconds of inactivity from the touch sensor to save power and wakes up when the touch sensor is activated.

## Data Packet Structure

The device sends data packets over BLE under the name "PUFF PACKET". The data packet consists of 16 bits:
- The first 15 bits represent the current reading (in 2's complement form).
- The last bit indicates touch sensor activity.

### Data Transmission 

- The second 8 bits are followed by the first 8 bits in the packet when transferred.
- Upon receiving, the data should be rearranged to its correct order.
- The last bit (LSB) shows the touch sensor activity and should be separated from the first 15 bits.

### Converting ADC Value to Voltage

To convert the 15-bit ADC value (in 2's complement form) to a decimal value, add an extra bit to the MSB:
- If the current MSB is 0, the new MSB will be 0.
- If the current MSB is 1, the new MSB will be 1.

Once converted to a 16-bit binary and then to a decimal number, the ADC value can be converted to voltage using the following formula:

Voltage = ADC_Value * Vref / 2^(Resolution of adc)

Where:
- **ADC_Value**: The decimal value of the ADC reading.
- **Vref**: Reference voltage (3.3V).
- **Resolution**: ADC resolution (14 bits).


- **ADC Resolution**: Configurable but should not exceed 14 bits (only 15 bits available).
- **BLE Transmission Rate**: Default is 10 Hz, can be changed in the code.

## Configuration

1. Ensure you have the nRF SDK version 2.6.1 installed.
2. Configure your development environment for the nRF52832 MDK. (Enable adc in the generated .dts file if error appears)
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
