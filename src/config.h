#ifndef CONFIG_H
#define CONFIG_H


#include <zephyr/bluetooth/uuid.h>


#define MAG_ONLY               1                                       //Only Mag sensor is used
#define IMU_ONLY               2                                       //Only IMU sensor is used
#define MAG_IMU                3                                       //Both Mag and IMU sensors are used 


#define SENSOR_TYPE            MAG_ONLY                                 //Choose the sensor type



#define MODE_RAW_DATA          1                                        //Define the mode of operation
#define MODE_PUFF_DETECTION    2

#define PUFF_DETECTION_FILTER  1                                        //Define the puff detection options
#define PUFF_DETECTION_MEAN    2


#define MODE                   MODE_PUFF_DETECTION                      //Choose the mode of operation
#define PUFF_DETECTION_OPTION  PUFF_DETECTION_FILTER                    //Choose the puff detection options


#define Transfer_every_MSEC 20                                          //data collection every 20ms
#define No_Touch_activity_thres_MSEC  30000                             //30 seconds of no touch activity before power off


#define BT_UUID_MY_CUSTOM_SERV_VAL BT_UUID_128_ENCODE(0x445817d2, 0x9e86, 4216, 8054, 0x703dc002ef41)       //Define the UUIDs
#define BT_UUID_MY_CUSTOM_SERVICE BT_UUID_DECLARE_128(BT_UUID_MY_CUSTOM_SERV_VAL)
#define BT_UUID_MY_CUSTOM_CHR_VAL BT_UUID_128_ENCODE(0x445817d2, 0x9e86, 4216, 8054, 0x703dc002ef42)
#define BT_UUID_MY_CUSTOM_CHR BT_UUID_DECLARE_128(BT_UUID_MY_CUSTOM_CHR_VAL)




#endif