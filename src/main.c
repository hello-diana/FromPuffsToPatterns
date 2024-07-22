#include <stdio.h>
#include <stdint.h>
#include <zephyr/drivers/i2c.h>
#include <zephyr/kernel.h>
#include <zephyr/logging/log.h>
#include <zephyr/drivers/gpio.h>
#include <zephyr/drivers/adc.h>
#include <zephyr/pm/pm.h>
#include <zephyr/pm/state.h>
#include <zephyr/pm/device.h>
#include <zephyr/pm/policy.h>
#include <zephyr/sys/poweroff.h>
#include <zephyr/bluetooth/conn.h>
#include <zephyr/bluetooth/gatt.h>
#include <zephyr/bluetooth/uuid.h>
#include <zephyr/bluetooth/bluetooth.h>

#define Transfer_every_MSEC 20                                          // ble data transfer time in milliseconds
#define No_Touch_activity_thres_MSEC  30000                              // 30 seconds of no touch activity before power off

#define LED                   24                                        //38 on ANNA and 24 on NRF52832


#define CURRENT               28                                        //28 on ANNA and 28 on NRF52832 (adc enabled pin)
#define SIGNAL                31                                        //25 on ANNA and 31 on NRF52832
#define TOUCH                 11                                        //34 on ANNA and 11 on NRF52832
#define TOUCH_MODE            19                                        //35 on ANNA and 19 on NRF52832


#define CURRENT_PWR           30                                        //26 on ANNA and 30 on NRF52832 (enable digitally to power the current sensor)
#define IMU_SCL               5                                         //23 on ANNA and 5 on NRF52832
#define IMU_SDA               14                                        //13 on ANNA and 14 on NRF52832
#define IMU_INT               4                                         //24 on ANNA and 4 on NRF52832
#define IMU_INT2              22                                        //36 on ANNA and 26 on NRF52832

#define UART_TX               3                                         //19 on ANNA and 3 on NRF52832
#define UART_RX               2                                         //20 on ANNA and 2 on NRF52832


#define IMU_I2C_ADDR 0x68 // I2C address of the IMU
#define PWR_MGMT0_REG 0x1F // Power management register of the IMU
#define POWER_DOWN_CMD 0x00 // Reserved bits set to 0, gyro and accel off

//---------------------------------------------------------------------------

#define ADC_RESOLUTION 14
#define ADC_GAIN ADC_GAIN_1_4
#define ADC_REFERENCE ADC_REF_VDD_1_4 
#define ADC_CHANNEL_ID 4
#define ADC_PORT SAADC_CH_PSELN_PSELN_AnalogInput4                      //AIN4 represents the current sensor (p.028)
#define ADC_BUFFER_SIZE 1

#define BT_UUID_MY_CUSTOM_SERV_VAL BT_UUID_128_ENCODE(0x445817d2, 0x9e86, 4216, 8054, 0x703dc002ef41)
#define BT_UUID_MY_CUSTOM_SERVICE BT_UUID_DECLARE_128(BT_UUID_MY_CUSTOM_SERV_VAL)
#define BT_UUID_MY_CUSTOM_CHR_VAL BT_UUID_128_ENCODE(0x445817d2, 0x9e86, 4216, 8054, 0x703dc002ef42)
#define BT_UUID_MY_CUSTOM_CHR BT_UUID_DECLARE_128(BT_UUID_MY_CUSTOM_CHR_VAL)

typedef struct __attribute__((packed)) {
    int16_t touch_sensor : 1;
    int16_t current_sensor : 15;
    
} sensor_data_t;

static sensor_data_t sensor_data;
LOG_MODULE_REGISTER(ble_test);
volatile bool ble_ready;

const struct device *gpio_dev;
struct k_work_delayable touch_monitor_work;

const struct device *i2c_dev;
const struct device *uart_dev;  // change the pins in the overlay file to match the hardware pins

// ----------------------------------------------------ADC Setup----------------------------------------------

static const struct device *adc_dev;
static struct adc_channel_cfg adc_channel_cfg;
static int16_t adc_buffer[ADC_BUFFER_SIZE];

static struct adc_channel_cfg adc_channel_cfg = {
    .channel_id = ADC_CHANNEL_ID,
    .differential = 0,
    .gain = ADC_GAIN,
    .reference = ADC_REFERENCE,
    #ifdef CONFIG_ADC_NRFX_SAADC
        .input_positive = ADC_PORT
    #endif
};

const struct adc_sequence sequence = {
    .channels = BIT(ADC_CHANNEL_ID),
    .buffer = adc_buffer,
    .buffer_size = sizeof(adc_buffer),
    .resolution = ADC_RESOLUTION,
};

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

// ---------------------------------------------------------------------------------------------------------




int power_down_imu(const struct device *i2c_dev) {
    return i2c_reg_write_byte(i2c_dev, IMU_I2C_ADDR, PWR_MGMT0_REG, POWER_DOWN_CMD);
}


// int power_down_imu(const struct device *i2c_dev) {
//     uint8_t power_down_cmd = POWER_DOWN_CMD;
//     uint8_t tx_buf[2] = {PWR_MGMT0_REG, power_down_cmd};
//     return i2c_write(i2c_dev, tx_buf, sizeof(tx_buf), IMU_I2C_ADDR);
// }

void update_and_notify_sensor_data(struct k_timer *dummy)
{
    k_work_submit(&touch_monitor_work.work);
}


void setup_touch_sensor_interrupt(void)
{
    gpio_pin_interrupt_configure(gpio_dev,TOUCH, GPIO_INT_LEVEL_ACTIVE);
    // Add any additional wake-up logic here
}


static void transfer_data_sleep(struct k_work *work)
{
    gpio_pin_set(gpio_dev,CURRENT_PWR, 1); //Turn on the current sensor

    static int above_threshold_counter = 0;

    int ret = adc_read(adc_dev, &sequence);
    if (ret) {
        LOG_ERR("ADC read failed (err %d)", ret);
    }
    sensor_data.current_sensor = adc_buffer[0];

    gpio_pin_set(gpio_dev,CURRENT_PWR, 0); //Turn off the current sensor


    int touch_sensor_value = gpio_pin_get(gpio_dev, TOUCH);
    sensor_data.touch_sensor = touch_sensor_value ? 1 : 0;
    


    if (sensor_data.touch_sensor ==0) {
        above_threshold_counter++;
        if (above_threshold_counter >= (No_Touch_activity_thres_MSEC) / Transfer_every_MSEC) {
            LOG_INF("Power off--[No activity detected]");
            setup_touch_sensor_interrupt();
            pm_device_action_run(gpio_dev, PM_DEVICE_ACTION_SUSPEND);
            sys_poweroff();
        }
    } else {
        above_threshold_counter = 0;
    }

    bt_gatt_notify(NULL, &my_custom_service.attrs[1], &sensor_data, sizeof(sensor_data));
}


K_TIMER_DEFINE(my_timer, update_and_notify_sensor_data, NULL);
K_WORK_DELAYABLE_DEFINE(touch_monitor_work, transfer_data_sleep);




int main(void)
{   
    gpio_dev = DEVICE_DT_GET(DT_NODELABEL(gpio0));
    if (!gpio_dev) {
        LOG_ERR("Failed to get binding for GPIO device");
        return -1;
    }

    gpio_pin_configure(gpio_dev,TOUCH, GPIO_INPUT);
    gpio_pin_configure(gpio_dev,CURRENT_PWR, GPIO_INPUT);

    

    adc_dev = DEVICE_DT_GET(DT_NODELABEL(adc));
    if (!adc_dev) {
        LOG_ERR("Failed to get ADC device");
        return -1;
    }

    int ret = adc_channel_setup(adc_dev, &adc_channel_cfg);
    if (ret) {
        LOG_ERR("Failed to configure ADC channel (err %d)", ret);
        return ret;
    }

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

    i2c_dev = DEVICE_DT_GET(DT_NODELABEL(i2c0));
    if (!i2c_dev) {
        LOG_ERR("Failed to get I2C device");
        return -1;
    }
    
    int ret_pow = power_down_imu(i2c_dev);
    if (ret_pow) {
        LOG_ERR("Failed to power down IMU (err %d)", ret_pow);
        // return ret_pow;
    }

    

    bt_conn_cb_register(&conn_callbacks);
    k_timer_start(&my_timer, K_MSEC(Transfer_every_MSEC), K_MSEC(Transfer_every_MSEC));          
    return 0;
}

