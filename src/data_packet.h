#ifndef DATA_PACKET_H
#define DATA_PACKET_H

    #include <stdint.h>
    #include "config.h" 

    #if SENSOR_TYPE == MAG_ONLY 

        #if MODE == MODE_PUFF_DETECTION

        typedef struct __attribute__((packed)) {
            #if SEND_TOUCH_BIT
                int touch_sensor : 4;                           //one bit for the touch sensor (only if enabled)
            #endif
            int8_t puff : 4;
        } sensor_data_t_mag;

        #elif MODE == MODE_RAW_DATA
            #if RAW_DATA_OPTION == RAW_COMBINED_MAGNITUDE

            typedef struct __attribute__((packed)) {
                #if SEND_TOUCH_BIT
                    int touch_sensor : 4;                        
                #endif
                uint16_t Combined_Magnitude : 16;
            } sensor_data_t_mag;                                 //touch sensor is the LSB if enabled

            #elif RAW_DATA_OPTION == RAW_ALL_AXIS

            typedef struct __attribute__((packed)) {
                #if SEND_TOUCH_BIT
                    int touch_sensor : 4;                        
                #endif
                int32_t mag_z : 20;
                int32_t mag_y : 20;
                int32_t mag_x : 20;
            } sensor_data_t_mag;                                //touch sensor is the LSB if enabled
            #endif

        #else
        #error "Unsupported MODE. Please define MODE as MODE_RAW_DATA or MODE_PUFF_DETECTION."
        #endif

        static sensor_data_t_mag sensor_data;

    #elif SENSOR_TYPE == IMU_ONLY 

        typedef struct __attribute__((packed)) {
            #if SEND_TOUCH_BIT
                int touch_sensor : 4;                        
            #endif
    
            int16_t gyro_z  : 16;
            int16_t gyro_y  : 16;
            int16_t gyro_x  : 16;
            int16_t accel_z : 16;
            int16_t accel_y : 16;
            int16_t accel_x : 16;

        } sensor_data_t_imu;                                     //acc_x is MSB and gyro_z is LSB

        static sensor_data_t_imu sensor_data;

    #elif SENSOR_TYPE == MAG_IMU 

        #if MODE == MODE_PUFF_DETECTION

        typedef struct __attribute__((packed)) {
            #if SEND_TOUCH_BIT
                int touch_sensor : 4;                        
            #endif
            int16_t gyro_z  : 16;
            int16_t gyro_y  : 16;
            int16_t gyro_x  : 16;
            int16_t accel_z : 16;
            int16_t accel_y : 16;
            int16_t accel_x : 16;
            int8_t puff : 4;
        } sensor_data_t_both;

        #elif MODE == MODE_RAW_DATA
            #if RAW_DATA_OPTION == RAW_COMBINED_MAGNITUDE

                typedef struct __attribute__((packed)) {
                    #if SEND_TOUCH_BIT
                        int touch_sensor : 4;                        
                    #endif
                    int16_t gyro_z  : 16;
                    int16_t gyro_y  : 16;
                    int16_t gyro_x  : 16;
                    int16_t accel_z : 16;
                    int16_t accel_y : 16;
                    int16_t accel_x : 16;
                    uint16_t Combined_Magnitude : 16;
                } sensor_data_t_both;
            #else

                typedef struct __attribute__((packed)) {
                    #if SEND_TOUCH_BIT
                        int touch_sensor : 4;                        
                    #endif
                    int16_t gyro_z  : 16;
                    int16_t gyro_y  : 16;
                    int16_t gyro_x  : 16;
                    int16_t accel_z : 16;
                    int16_t accel_y : 16;
                    int16_t accel_x : 16;
                    int32_t mag_z : 20;
                    int32_t mag_y : 20;
                    int32_t mag_x : 20;
                } sensor_data_t_both;

            #endif
        #else
        #error "Unsupported MODE. Please define MODE as MODE_RAW_DATA or MODE_PUFF_DETECTION."
        #endif

        static sensor_data_t_both sensor_data;

    #else
    #error "Unsupported SENSOR_TYPE. Please define SENSOR_TYPE as MAG_ONLY, IMU_ONLY, or MAG_IMU."
    #endif
#endif