// ble.c
#include "ble.h"
#include <zephyr/bluetooth/uuid.h>
#include "config.h"

// Logging module
LOG_MODULE_REGISTER(ble_test);

// Global BLE readiness flag
volatile bool ble_ready = false;

// BLE discovery parameters
static struct bt_gatt_discover_params discover_params;

// Advertisement data
static const struct bt_data ad[] = {
    BT_DATA_BYTES(BT_DATA_FLAGS, (BT_LE_AD_GENERAL | BT_LE_AD_NO_BREDR)),
    BT_DATA_BYTES(BT_DATA_UUID128_ALL, BT_UUID_MY_CUSTOM_SERV_VAL),
};

// Read callback for GATT characteristic

// CCC configuration change callback
extern void ccc_cfg_changed(const struct bt_gatt_attr *attr, uint16_t value) {
    bool notif_enabled = (value == BT_GATT_CCC_NOTIFY);
    if (notif_enabled) {
        LOG_INF("Notifications enabled");
    } else {
        LOG_INF("Notifications disabled");
    }
}


// Bluetooth ready callback
void bt_ready(int err) {
    if (err) {
        LOG_ERR("Bluetooth initialization failed (err %d)", err);
        return;
    }
    LOG_INF("Bluetooth initialized");
    ble_ready = true;
}

// Initialize Bluetooth
int init_ble(void) {
    LOG_INF("Initializing BLE...");
    int err = bt_enable(bt_ready);
    if (err) {
        LOG_ERR("Bluetooth initialization failed (err %d)", err);
        return err;
    }
    return 0;
}

// Notification callback for subscribed clients
static uint8_t notify_cb(struct bt_conn *conn, struct bt_gatt_subscribe_params *params, const void *buf, uint16_t len) {
    LOG_INF("Notification received: %s", (char *)buf);
    return BT_GATT_ITER_CONTINUE;
}

// Subscription parameters
static struct bt_gatt_subscribe_params subscribe_params = {
    .ccc_handle = 0,
    .value_handle = 0,
    .notify = notify_cb,
    .value = BT_GATT_CCC_NOTIFY,
};

// Discovery callback for GATT attributes
static uint8_t discover_func(struct bt_conn *conn, const struct bt_gatt_attr *attr, struct bt_gatt_discover_params *params) {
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

// Connection callback function
static void connected(struct bt_conn *conn, uint8_t err) {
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


struct bt_conn_cb conn_callbacks = {
    .connected = connected,
    .disconnected = NULL,
};


// BLE connection callback structure

void start_ble_advertising(void) {
    int err= bt_le_adv_start(BT_LE_ADV_CONN_NAME, ad, ARRAY_SIZE(ad), NULL, 0);

    if (err) {
        LOG_INF("Advertising failed");
        return;
    }
    bt_conn_cb_register(&conn_callbacks);

}
