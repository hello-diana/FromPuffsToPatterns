#include <stdio.h>
#include <stdint.h>
#include <stdbool.h>
#include <string.h>
#include <math.h>
#include <zephyr/kernel.h>
#include <zephyr/logging/log.h>
#include <zephyr/drivers/gpio.h>
#include <zephyr/drivers/adc.h>
#include <zephyr/pm/pm.h>
#include <zephyr/pm/state.h>
#include <zephyr/pm/device.h>
#include <zephyr/pm/policy.h>
#include <zephyr/drivers/i2c.h>
#include <zephyr/sys/poweroff.h>
#include <zephyr/bluetooth/conn.h>
#include <zephyr/bluetooth/gatt.h>
#include <zephyr/bluetooth/uuid.h>
#include <zephyr/bluetooth/bluetooth.h>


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

// ---------------------------------------------------------------------------------------------------------
// ----------------------------------------------------PIN DEFINITIONS--------------------------------------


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



// ---------------------------------------------------------------------------------------------------------
// ----------------------------------------------------STRUCTURES-------------------------------------------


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


LOG_MODULE_REGISTER(ble_test);
volatile bool ble_ready;



const struct device *gpio_dev;
struct k_work_delayable touch_monitor_work;

static const struct device *i2c_dev;
static const struct device *i2c_dev_imu;

const struct device *uart_dev;                                              

// ---------------------------------------------------------------------------------------------------------
// ----------------------------------------------------BLE Setup--------------------------------------------

static struct bt_gatt_discover_params discover_params;


static const struct bt_data ad[] = {
    BT_DATA_BYTES(BT_DATA_FLAGS, (BT_LE_AD_GENERAL | BT_LE_AD_NO_BREDR)),
    BT_DATA_BYTES(BT_DATA_UUID128_ALL, BT_UUID_MY_CUSTOM_SERV_VAL),
};

ssize_t my_read_data(struct bt_conn *conn, const struct bt_gatt_attr *attr, void *buf, uint16_t len, uint16_t offset)
{
    return bt_gatt_attr_read(conn, attr, buf, len, offset, attr->user_data, sizeof(sensor_data));
}

static void ccc_cfg_changed(const struct bt_gatt_attr *attr, uint16_t value)
{
    bool notif_enabled = (value == BT_GATT_CCC_NOTIFY);
    if (notif_enabled) {
        LOG_INF("Notifications enabled");
    } else {
        LOG_INF("Notifications disabled");
    }
}

BT_GATT_SERVICE_DEFINE(my_custom_service,
    BT_GATT_PRIMARY_SERVICE(BT_UUID_MY_CUSTOM_SERVICE),
    BT_GATT_CHARACTERISTIC(BT_UUID_MY_CUSTOM_CHR, BT_GATT_CHRC_READ | BT_GATT_CHRC_NOTIFY, BT_GATT_PERM_READ, my_read_data, NULL, &sensor_data),
    BT_GATT_CCC(ccc_cfg_changed, BT_GATT_PERM_READ | BT_GATT_PERM_WRITE),
);

void bt_ready(int err)
{
    if (err) {
        LOG_ERR("Bluetooth initialization failed (err %d)\n", err);
        return;
    }
    LOG_INF("Bluetooth initialized\n");
    ble_ready = true;
}

int init_ble(void)
{
    LOG_INF("Init BLE");
    int err = bt_enable(bt_ready);
    if (err) {
        LOG_ERR("Bluetooth initialization failed (err %d)\n", err);
        return err;
    }
    return 0;
}

static uint8_t notify_cb(struct bt_conn *conn, struct bt_gatt_subscribe_params *params, const void *buf, uint16_t len)
{
    LOG_INF("Notification received: %s", (char *)buf);
    return BT_GATT_ITER_CONTINUE;
}

static struct bt_gatt_subscribe_params subscribe_params = {
    .ccc_handle = 0,
    .value_handle = 0,
    .notify = notify_cb,
    .value = BT_GATT_CCC_NOTIFY,
};

static uint8_t discover_func(struct bt_conn *conn, const struct bt_gatt_attr *attr, struct bt_gatt_discover_params *params)
{
    if (!attr) {
        LOG_INF("Discover complete");
        memset(params, 0, sizeof(*params));
        return BT_GATT_ITER_STOP;
    }

    if (!bt_uuid_cmp(params->uuid, BT_UUID_GATT_CCC)) {
        LOG_INF("CCC handle discovered");
        subscribe_params.ccc_handle = attr->handle;
    } else if (!bt_uuid_cmp(params->uuid, BT_UUID_MY_CUSTOM_CHR)) {
        LOG_INF("Characteristic handle discovered");
        subscribe_params.value_handle = attr->handle;
    }

    if (subscribe_params.ccc_handle && subscribe_params.value_handle) {
        int rc = bt_gatt_subscribe(conn, &subscribe_params);
        if (rc) {
            LOG_ERR("Subscribe failed (err %d)", rc);
        } else {
            LOG_INF("Subscribed");
        }
        memset(params, 0, sizeof(*params));
        return BT_GATT_ITER_STOP;
    }

    return BT_GATT_ITER_CONTINUE;
}

static void connected(struct bt_conn *conn, uint8_t err)
{
    if (err) {
        LOG_ERR("Failed to connect (err %u)", err);
        return;
    }

    LOG_INF("Connected");

    discover_params.uuid = BT_UUID_GATT_CCC;
    discover_params.func = discover_func;
    discover_params.start_handle = 1;
    discover_params.end_handle = 0xffff;
    discover_params.type = BT_GATT_DISCOVER_CHARACTERISTIC;

    int rc = bt_gatt_discover(conn, &discover_params);
    if (rc) {
        LOG_ERR("Discover failed (err %d)", rc);
    }
}

static struct bt_conn_cb conn_callbacks = {
    .connected = connected,
    .disconnected = NULL,
};

// ******************************** SENSOR_TYPE == MAG_ONLY || SENSOR_TYPE == MAG_IMU ************************************************

#if SENSOR_TYPE == MAG_ONLY || SENSOR_TYPE == MAG_IMU

    #if MODE == MODE_PUFF_DETECTION

    // ---------------------------------------------------------------------------------------------------------
    // -----------------------------------------PEAK DETECTION WITH FILTER--------------------------------------


        #if PUFF_DETECTION_OPTION == PUFF_DETECTION_FILTER 

        #define WINDOW_SIZE    10   // Define based on rolling window size
        #define TEMPLATE_SIZE  10   // Define based on the template size
        #define THRESHOLD      200  // Define based on the threshold value

        int16_t square_template[TEMPLATE_SIZE] = {1, 1, 1, 1, 1, 0, 0, 0, 0, 0};

        static bool is_peak = false;
        static bool mean_initialized = false; 
        static int16_t rolling_window[WINDOW_SIZE];
        static int counter = 0;
        static float mean = 0.0;



        void add_data_to_window(int16_t new_data, int windowsize) {
            for (int i = 0; i < windowsize - 1; i++) {
                rolling_window[i] = rolling_window[i + 1];
            }
            // Add new data at the end
            rolling_window[windowsize - 1] = new_data;
        }

        // Function to calculate correlation between two arrays
        float calculate_correlation(int16_t *window_values, int16_t *template, int size) {
            float correlation = 0.0;
            for (int i = 0; i < size; i++) {
                correlation += (float)(window_values[i] * template[i]);
            }
            return correlation;
        }

        int detect_peaks_realtime(int16_t *rolling_window, float mean, int16_t *template, float threshold) {
            // Adjust the window values by subtracting the mean
            int16_t adjusted_window[WINDOW_SIZE];
            for (int i = 0; i < WINDOW_SIZE; i++) {
                adjusted_window[i] = rolling_window[i] - (int16_t)mean;
            }

            float correlation = calculate_correlation(adjusted_window, template, TEMPLATE_SIZE);

            if (correlation > threshold && !is_peak) {
                is_peak = true;
                return 1;  // Indicates a peak start or end based on orientation
            } else if (correlation < threshold && is_peak) {
                is_peak = false;
                return 2;  // Indicates a peak start or end based on orientation
            }

            return 0;  // No peak detected
        }


        int peak_detection_filter (int16_t new_data) {
            // Update rolling window
            add_data_to_window(new_data, WINDOW_SIZE);
            counter++;

            if (!mean_initialized) {
                mean = new_data;
                mean_initialized = true;
                return -1;  // Skip further processing for the first data point
            }



            mean = ((mean * (counter - 1)) + new_data) / counter;

            if (counter >= TEMPLATE_SIZE) {
                int output = detect_peaks_realtime(rolling_window, mean, square_template, THRESHOLD);

                return output;

            }
        }
        // ---------------------------------------------------------------------------------------------------------
        // --------------------------------------PEAK DETECTION WITH MEAN AND THRESHOLD-----------------------------


        #elif PUFF_DETECTION_OPTION == PUFF_DETECTION_MEAN

        #define WINDOW_SIZE_2            15      // Window size for mean calcuation
        #define DEVIATION_THRESHOLD      25      // Devation from mean
        #define DISTANCE_THRESHOLD       100     // Minimum spacing between detections

        static int16_t rolling_window[WINDOW_SIZE_2];
        static int counter_2 = 0;
        static int last_output = 2;
        static int distance_counter = 0;


        void add_data_to_window(int16_t new_data, int windowsize) {
            for (int i = 0; i < windowsize - 1; i++) {
                rolling_window[i] = rolling_window[i + 1];
            }
            // Add new data at the end
            rolling_window[windowsize - 1] = new_data;
        }

        float calculate_mean(int16_t *window, int size) {
            int sum = 0;
            for (int i = 0; i < size; i++) {
                sum += window[i];
            }
            return (float)sum / size;
        }

        // Function to detect outliers based on a fixed threshold
        int detect_outliers_fixed_threshold(int16_t *window, int size, float deviation_threshold, int distance_threshold, int *distance_counter) {
            float window_mean = calculate_mean(window, size);

            // Check if the last element deviates from the mean
            if (fabs(window[size - 1] - window_mean) > deviation_threshold) {
                // Check if distance conditions are met
                if (*distance_counter == 0 || *distance_counter > distance_threshold) {
                    *distance_counter = 0; 

                    if (last_output == 1) {
                        last_output = 2;
                    } else {
                        last_output = 1;
                    }
                    return last_output;
                }
            }

            return 0;  // No outlier detected
        }


        int peak_detection_mean (int16_t new_data) {
            add_data_to_window(new_data, WINDOW_SIZE_2);
            counter_2++;

            if (counter_2 >= WINDOW_SIZE_2) {
                distance_counter++;
            
                int output = detect_outliers_fixed_threshold(rolling_window, WINDOW_SIZE_2, DEVIATION_THRESHOLD, DISTANCE_THRESHOLD, &distance_counter);
                return output;
                }
        }
        #else
        #error "Unsupported PUFF_DETECTION_OPTION. Please define PUFF_DETECTION_OPTION as PUFF_DETECTION_FILTER or PUFF_DETECTION_MEAN."
        #endif
    #endif


    // ---------------------------------------------------------------------------------------------------------
    // -------------------------------------READ DATA AND SLEEP-------------------------------------------------


    static int above_threshold_counter = 0;



    void setup_touch_sensor_interrupt(void)
    {
        gpio_pin_interrupt_configure(gpio_dev,TOUCH, GPIO_INT_LEVEL_ACTIVE);
        // Add any additional wake-up logic here
    }

    static void enter_sleep_mode(void)
    {
        gpio_pin_set(gpio_dev, LED, 0);
        setup_touch_sensor_interrupt();
        pm_device_action_run(gpio_dev, PM_DEVICE_ACTION_SUSPEND);
        sys_poweroff();
    }


    #if MODE == MODE_PUFF_DETECTION
    static bool previous_activity_state = false;

    void sleeping_condition_notify(int puff_detected, int touch_sensor_value)
    {
        if (puff_detected == 0 && touch_sensor_value == 0) {
            above_threshold_counter++;
            if (previous_activity_state) {
                sensor_data.puff = 0;
                bt_gatt_notify(NULL, &my_custom_service.attrs[2], &sensor_data, sizeof(sensor_data));  //remove after testing
                previous_activity_state = false;
            }

            if (above_threshold_counter >= (No_Touch_activity_thres_MSEC / Transfer_every_MSEC)) {
                above_threshold_counter = 0;
                LOG_INF("Power off--[No activity detected]");
                enter_sleep_mode();
            }
        } else if (puff_detected == 0 && touch_sensor_value == 1) {
            if (previous_activity_state) {
                sensor_data.puff = 0;
                bt_gatt_notify(NULL, &my_custom_service.attrs[2], &sensor_data, sizeof(sensor_data)); //remove after testing
                previous_activity_state = false;
            }
            above_threshold_counter = 0;
            k_msleep(1500);  // Wait for 15 seconds before checking again
        } else {
            above_threshold_counter = 0;
            if (!previous_activity_state) {
                sensor_data.puff = puff_detected;
                bt_gatt_notify(NULL, &my_custom_service.attrs[2], &sensor_data, sizeof(sensor_data));
                previous_activity_state = true;
            }
        }
    }
    #endif

    int32_t  i2c_read_custom(void)
    {

        int ret= gpio_pin_set(gpio_dev, MAG_PWR, 1); //Turn on the Mag sensor

        if (ret) {
            LOG_ERR("Mag power on failed (err %d)", ret);
        }
        // Step 1: Send measurement command to the sensor
        uint8_t measurement_cmd[] = {MEASUREMENT_CMD_REG, MEASUREMENT_CMD_VAL};
        ret = i2c_write(i2c_dev, measurement_cmd, sizeof(measurement_cmd), MMC5633NJL_ADDRESS);
        if (ret) {
            LOG_ERR("Failed to send measurement command (err %d)", ret);
            return -1; 
        }
        k_msleep(5);

        // Step 2: Read 9 bytes of data starting from the data register
        uint8_t reg_addr = DATA_START_REG;
        uint8_t data[9];

        ret = i2c_write_read(i2c_dev, MMC5633NJL_ADDRESS, &reg_addr, sizeof(reg_addr), data, sizeof(data));
        if (ret) {
            LOG_ERR("I2C read failed (err %d)", ret);
            return -1;
        }

        
        gpio_pin_set(gpio_dev, MAG_PWR, 0);     //Turn off the Mag sensor

        // Step 3: Process the raw sensor data to calculate magnitude squared
        int32_t x = (data[0] << 12) | (data[1] << 4) | (data[6] & 0x0F);
        int32_t y = (data[2] << 12) | (data[3] << 4) | (data[7] & 0x0F);
        int32_t z = (data[4] << 12) | (data[5] << 4) | (data[8] & 0x0F);

        // Convert raw data to milligauss (mG) and compute magnitude squared
        float x_mg = x * CONVERSION_FACTOR;
        float y_mg = y * CONVERSION_FACTOR;
        float z_mg = z * CONVERSION_FACTOR;
        int16_t magnitude_squared = sqrt((x_mg * x_mg) + (y_mg * y_mg) + (z_mg * z_mg));

        return magnitude_squared; 
    }
#endif

#if SENSOR_TYPE == MAG_ONLY

    void update_and_notify_sensor_data(struct k_timer *dummy)
    {
        k_work_submit(&touch_monitor_work.work);
    }

    static void transfer_data_sleep(struct k_work *work)
    {    
        gpio_pin_set(gpio_dev, LED, 1);
        int touch_sensor_value = gpio_pin_get(gpio_dev, TOUCH);

        int16_t mag_data = i2c_read_custom();


    // Mode-based processing
    #if MODE == MODE_RAW_DATA
            sensor_data.Combined_Magnitude = mag_data;
            
            
            if (touch_sensor_value ==0) {
                above_threshold_counter++;
                if (above_threshold_counter >= (No_Touch_activity_thres_MSEC) / Transfer_every_MSEC) {
                    above_threshold_counter = 0;
                    LOG_INF("Power off--[No activity detected]");
                    enter_sleep_mode();
                }
            } else {
                above_threshold_counter = 0;
            }
            bt_gatt_notify(NULL, &my_custom_service.attrs[2], &sensor_data, sizeof(sensor_data)); 
            // Data will ge received in little ending-- last 8 bits then first 8 bits (if touch sensor included then its the last bit after rearranging)

    #elif MODE == MODE_PUFF_DETECTION

        #if PUFF_DETECTION_OPTION == PUFF_DETECTION_FILTER
            int puff_detected = peak_detection_filter(mag_data);
            sleeping_condition_notify(puff_detected, touch_sensor_value);
        
        #elif PUFF_DETECTION_OPTION == PUFF_DETECTION_MEAN
            int puff_detected = peak_detection_mean(mag_data);
            sleeping_condition_notify(puff_detected, touch_sensor_value);
        
        #else
            LOG_ERR("Invalid Puff Detection Option");
        #endif

    #else
        LOG_ERR("Invalid Mode");
    #endif
    }


    K_TIMER_DEFINE(my_timer, update_and_notify_sensor_data, NULL);
    K_WORK_DELAYABLE_DEFINE(touch_monitor_work, transfer_data_sleep);


#endif

// ***************************************************************************************************************************************
// ******************************************** SENSOR_TYPE == IMU_ONLY ******************************************************************
#if SENSOR_TYPE == IMU_ONLY || SENSOR_TYPE == MAG_IMU

    #define DATA_LENGTH             12     // Adjust based on IMU output data length

    static int imu_read_data(void)
    {
        gpio_pin_set(gpio_dev, IMU_PWR, 1);


        // Set IMU to active mode by writing to the power management register
        uint8_t power_cmd[] = {PWR_MGMT0_REG, PWR_MGMT0_CONFIG};  // Adjust command as needed
        int ret = i2c_write(i2c_dev_imu, power_cmd, sizeof(power_cmd), IMU_I2C_ADDR);
        if (ret) {
            LOG_ERR("Failed to initialize IMU (error %d)", ret);
            return ret;
        }

        uint8_t data[DATA_LENGTH];

        // Read 6 bytes of accelerometer data and 6 bytes of gyroscope data
        uint8_t reg_addr_imu = IMU_DATA_START_REG;
        ret = i2c_write_read(i2c_dev_imu, IMU_I2C_ADDR, &reg_addr_imu, sizeof(reg_addr_imu), data, DATA_LENGTH);
        if (ret) {
            LOG_ERR("IMU accelerometer and gyroscope data read failed (error %d)", ret);
            return ret;
        }

        gpio_pin_set(gpio_dev, IMU_PWR, 0);

        // Store accelerometer data
        sensor_data.accel_x = (data[0] << 8) | data[1];
        sensor_data.accel_y = (data[2] << 8) | data[3];
        sensor_data.accel_z = (data[4] << 8) | data[5];

    
        sensor_data.gyro_x = (data[6] << 8) | data[7];
        sensor_data.gyro_y = (data[8] << 8) | data[9];
        sensor_data.gyro_z = (data[10] << 8) | data[11];

        return 0;
    }
#endif

#if SENSOR_TYPE == IMU_ONLY
    void update_and_notify_sensor_data(struct k_timer *dummy)
    {
        k_work_submit(&touch_monitor_work.work);
    }

    static void transfer_imu_data(struct k_work *work)
    {
        gpio_pin_set(gpio_dev, LED, 1);

        if (imu_read_data() == 0) {
            bt_gatt_notify(NULL, &my_custom_service.attrs[2], &sensor_data, sizeof(sensor_data)); 
            // Data will be received in little ending-- last 8 bits then first 8 bits (Once converted on the receiver side acc_x (16 bits) is the MSB and gyro_z (16 bits) is the LSB)
        }
    }

    K_TIMER_DEFINE(my_timer, update_and_notify_sensor_data, NULL);
    K_WORK_DELAYABLE_DEFINE(touch_monitor_work, transfer_imu_data);

#endif

// ***************************************************************************************************************************************
// ******************************************** SENSOR_TYPE == MAG_IMU *******************************************************************

#if SENSOR_TYPE == MAG_IMU

    void update_and_notify_sensor_data(struct k_timer *dummy)
    {
        k_work_submit(&touch_monitor_work.work);
    }

    static void transfer_Both_data(struct k_work *work)
    {
        gpio_pin_set(gpio_dev, LED, 1);
        int touch_sensor_value = gpio_pin_get(gpio_dev, TOUCH);

        int16_t mag_data = i2c_read_custom();



        #if MODE == MODE_RAW_DATA
                sensor_data.Combined_Magnitude = mag_data;


                if (touch_sensor_value ==0) {
                    above_threshold_counter++;
                    if (above_threshold_counter >= (No_Touch_activity_thres_MSEC) / Transfer_every_MSEC) {
                        above_threshold_counter = 0;
                        LOG_INF("Power off--[No activity detected]");
                        enter_sleep_mode();
                        }
                    } else {
                        above_threshold_counter = 0;
                    }

        #elif MODE == MODE_PUFF_DETECTION

            #if PUFF_DETECTION_OPTION == PUFF_DETECTION_FILTER
                int puff_detected = peak_detection_filter(mag_data);
                sleeping_condition_notify(puff_detected, touch_sensor_value);
            
            #elif PUFF_DETECTION_OPTION == PUFF_DETECTION_MEAN
                int puff_detected = peak_detection_mean(mag_data);
                sleeping_condition_notify(puff_detected, touch_sensor_value);
            
            #else
                LOG_ERR("Invalid Puff Detection Option");
            #endif

        #else
            LOG_ERR("Invalid Mode");
        #endif

        if (imu_read_data() != 0) {
            
            printf("Error: IMU read unsuccessful\n");
            return;
        }
        
        bt_gatt_notify(NULL, &my_custom_service.attrs[2], &sensor_data, sizeof(sensor_data));
        // Data will be received in little ending-- last 8 bits then first 8 bits (Once converted on the receiver side acc_x (16 bits) is the MSB and Mag_data (x bits depending on the mode) is the LSB)
    }

    K_TIMER_DEFINE(my_timer, update_and_notify_sensor_data, NULL);
    K_WORK_DELAYABLE_DEFINE(touch_monitor_work, transfer_Both_data);


#endif

// ***************************************************************************************************************************************


int main(void)
{   
    gpio_dev = DEVICE_DT_GET(DT_NODELABEL(gpio0));
    if (!gpio_dev) {
        LOG_ERR("Failed to get binding for GPIO device");
        return -1;
    }

    gpio_pin_configure(gpio_dev,TOUCH, GPIO_INPUT);

    gpio_pin_configure(gpio_dev, LED, GPIO_OUTPUT);

#if SENSOR_TYPE == MAG_ONLY  || SENSOR_TYPE == MAG_IMU || SENSOR_TYPE == IMU_ONLY

#if SENSOR_TYPE == MAG_ONLY || SENSOR_TYPE == MAG_IMU

    gpio_pin_configure(gpio_dev, MAG_PWR, GPIO_OUTPUT);


    // Initialize the I2C device
    i2c_dev = DEVICE_DT_GET(DT_NODELABEL(i2c0)); // Adjust to the correct I2C bus label
    if (!i2c_dev) {
        LOG_ERR("Failed to get I2C device binding");
        return -1;
    }
#endif
#if SENSOR_TYPE == IMU_ONLY || SENSOR_TYPE == MAG_IMU

    gpio_pin_configure(gpio_dev, IMU_PWR, GPIO_OUTPUT);


    // Initialize the I2C device
    i2c_dev_imu = DEVICE_DT_GET(DT_NODELABEL(i2c1)); // Adjust to the correct I2C bus label
    if (!i2c_dev_imu) {
        LOG_ERR("Failed to get I2C device binding for IMU");
        return -1;
    }
#endif
#endif

    init_ble();
    while (!ble_ready) {
        LOG_INF("BLE stack not ready");
        k_msleep(100);
    }
    LOG_INF("BLE stack ready");

    int err = bt_le_adv_start(BT_LE_ADV_CONN_NAME, ad, ARRAY_SIZE(ad), NULL, 0);
    if (err) {
        LOG_INF("Advertising failed");
        return err;
    }

    bt_conn_cb_register(&conn_callbacks);
    k_timer_start(&my_timer, K_MSEC(Transfer_every_MSEC), K_MSEC(Transfer_every_MSEC));          
    return 0;
}

