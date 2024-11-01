// ble.h
#ifndef BLE_H
#define BLE_H

#include <zephyr/bluetooth/bluetooth.h>
#include <zephyr/bluetooth/conn.h>
#include <zephyr/bluetooth/gatt.h>
#include <zephyr/logging/log.h>
#include "data_packet.h"   
#include "config.h"   

extern volatile bool ble_ready;


extern void ccc_cfg_changed(const struct bt_gatt_attr *attr, uint16_t value); // Declaration


// Function declarations
int init_ble(void);
void bt_ready(int err);
void start_ble_advertising(void); // New function to handle advertising from ble.c

#endif // BLE_H

