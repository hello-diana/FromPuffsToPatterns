#ifndef PIN_CONFIG_H
#define PIN_CONFIG_H


#define LED                   24                                        //38 on ANNA and 24 on NRF52832
#define SIGNAL                31                                        //25 on ANNA and 31 on NRF52832
#define TOUCH                 11                                        //34 on ANNA and 11 on NRF52832
#define TOUCH_MODE            19                                        //35 on ANNA and 19 on NRF52832


#define MAG_PWR               28                                        //28 on ANNA and 28 on NRF52832 (enable digitally to power the Mag sensor)
#define MAG_SCL               5                                         //23 on ANNA and 05 on NRF52832
#define MAG_SDA               14                                        //13 on ANNA and 14 on NRF52832

#define MMC5633NJL_ADDRESS       0x30                                   //I2C address of MMC5633NJL sensor
#define MEASUREMENT_CMD_REG      0x1B                                   //Register for measurement command
#define MEASUREMENT_CMD_VAL      0x21                                   //Command value to start measurement
#define DATA_START_REG           0x00                                   //Starting register for sensor data read
#define CONVERSION_FACTOR        0.0625f                                //Conversion factor for milligauss



#define IMU_PWR               29                                        //27 on ANNA and 29 on NRF52832 (enable digitally to power the IMU sensor)
#define IMU_SCL               25                                        //30 on ANNA and 25 on NRF52832
#define IMU_SDA               27                                        //29 on ANNA and 27 on NRF52832
#define IMU_INT               4                                         //24 on ANNA and 04 on NRF52832
#define IMU_INT2              22                                        //36 on ANNA and 22 on NRF52832

#define IMU_I2C_ADDR         0x68                                       //I2C address of the IMU
#define PWR_MGMT0_REG        0x1F                                       //Power management register of the IMU
#define PWR_MGMT0_CONFIG     0x0F                                       //Power management configuration of the IMU (acc and gyro enabled to low noise mode)
#define IMU_DATA_START_REG   0x0B                                       //Replace with the actual starting register for data




#define BATT_ADC              15                                         //14 on ANNA and 15 on NRF52832 (No Analog Input)
#define BATT_ADC_GPIO         16                                         //15 on ANNA and 16 on NRF52832 (No Analog Input)

#define UART_TX               3                                          //19 on ANNA and 3 on NRF52832
#define UART_RX               2                                          //20 on ANNA and 2 on NRF52832

#endif