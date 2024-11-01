#ifndef DATA_PACKET_H
#define DATA_PACKET_H

    #include <stdint.h>
    #include "config.h" 

    #if SENSOR_TYPE == MAG_ONLY 

        #if MODE == MODE_PUFF_DETECTION

        typedef struct __attribute__((packed)) {
            uint8_t puff : 2;
        } sensor_data_t_mag;

        #elif MODE == MODE_RAW_DATA

        typedef struct __attribute__((packed)) {
            int16_t Combined_Magnitude : 16;
        } sensor_data_t_mag;

        // typedef struct __attribute__((packed)) {
        //     int16_t touch_sensor : 1;
        //     int16_t Combined_Magnitude : 15; 
        // } sensor_data_t_mag; //touch sensor is the LSB

        #else
        #error "Unsupported MODE. Please define MODE as MODE_RAW_DATA or MODE_PUFF_DETECTION."
        #endif

        static sensor_data_t_mag sensor_data;

    #elif SENSOR_TYPE == IMU_ONLY 

        typedef struct __attribute__((packed)) {
    
            int16_t gyro_z  : 16;
            int16_t gyro_y  : 16;
            int16_t gyro_x  : 16;
            int16_t accel_z : 16;
            int16_t accel_y : 16;
            int16_t accel_x : 16;

        } sensor_data_t_imu; // acc_x is MSB and gyro_z is LSB

        static sensor_data_t_imu sensor_data;

    #elif SENSOR_TYPE == MAG_IMU 

        #if MODE == MODE_PUFF_DETECTION

        typedef struct __attribute__((packed)) {
            uint8_t puff : 2;
            int16_t gyro_z  : 16;
            int16_t gyro_y  : 16;
            int16_t gyro_x  : 16;
            int16_t accel_z : 16;
            int16_t accel_y : 16;
            int16_t accel_x : 16;
        } sensor_data_t_both;

        #elif MODE == MODE_RAW_DATA

        typedef struct __attribute__((packed)) {
            int16_t Combined_Magnitude : 16;
            int16_t gyro_z  : 16;
            int16_t gyro_y  : 16;
            int16_t gyro_x  : 16;
            int16_t accel_z : 16;
            int16_t accel_y : 16;
            int16_t accel_x : 16;
        } sensor_data_t_both;

        

        #else
        #error "Unsupported MODE. Please define MODE as MODE_RAW_DATA or MODE_PUFF_DETECTION."
        #endif

        static sensor_data_t_both sensor_data;



    #else
    #error "Unsupported SENSOR_TYPE. Please define SENSOR_TYPE as MAG_ONLY, IMU_ONLY, or MAG_IMU."
    #endif
#endif