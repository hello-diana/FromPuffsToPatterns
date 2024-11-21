#ifndef CONFIG_H
#define CONFIG_H


#include <zephyr/bluetooth/uuid.h>

#define OFF                   0                                                                                //Define the states
#define ON                    1                                                                                //Define the states


#define MAG_ONLY               1                                                                                //Only Mag sensor is used
#define IMU_ONLY               2                                                                                //Only IMU sensor is used
#define MAG_IMU                3                                                                                //Both Mag and IMU sensors are used 

#define MODE_RAW_DATA          1                                                                                 //Modes of operation
#define MODE_PUFF_DETECTION    2

//Raw mode options
#define RAW_COMBINED_MAGNITUDE 1                                                                                 //Data first converted to milligauss then combined as sqrt(x^2 + y^2 + z^2)
#define RAW_ALL_AXIS           2                                                                                 //All axis raw data before conversion
//Puff detection options
#define PUFF_DETECTION_FILTER  1                                                                                 //Puff detection using a filter
#define PUFF_DETECTION_MEAN    2                                                                                 //Puff detection using mean


#define TRANSFER_EVERY_MSEC    20                                                                                //Data collection every 20ms
#define NO_TOUCH_TRESH_MSEC    30000                                                                             //30 seconds of no touch activity before power off


#define BT_UUID_MY_CUSTOM_SERV_VAL BT_UUID_128_ENCODE(0x445817d2, 0x9e86, 4216, 8054, 0x703dc002ef41)            //Define the UUIDs
#define BT_UUID_MY_CUSTOM_SERVICE BT_UUID_DECLARE_128(BT_UUID_MY_CUSTOM_SERV_VAL)
#define BT_UUID_MY_CUSTOM_CHR_VAL BT_UUID_128_ENCODE(0x445817d2, 0x9e86, 4216, 8054, 0x703dc002ef42)
#define BT_UUID_MY_CUSTOM_CHR BT_UUID_DECLARE_128(BT_UUID_MY_CUSTOM_CHR_VAL)


#define SENSOR_TYPE            MAG_ONLY                                                                          //Choose the sensor type
#define MODE                   MODE_RAW_DATA                                                                     //Choose the mode of operation of the device
#define SEND_TOUCH_BIT         ON                                                                             //Choose whether to send touch sensor data or not


#if MODE == MODE_PUFF_DETECTION
    #define PUFF_DETECTION_OPTION  PUFF_DETECTION_FILTER                                                        //Choose the puff detection options

#elif MODE == MODE_RAW_DATA
    #define RAW_DATA_OPTION        RAW_ALL_AXIS                                                        //Choose the raw data option

#else
    #error "Invalid mode selected in configuration"
#endif


#endif