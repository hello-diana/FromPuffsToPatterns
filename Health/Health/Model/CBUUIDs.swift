//
//  CBUUIDs.swift
//  Health
//
//  Created by Yiyang Wang on 3/31/24.
//

import Foundation
import CoreBluetooth

struct CBUUIDs{
    
//    static let kBLEService_UUID = "76345df9-7f2e-b3fb-7013-dddc1648bebb"
//    static let kBLE_Characteristic_uuid_1 = "76345dfa-7f2e-b3fb-7013-dddc1648bebb"
    static let kBLEService_UUID = "445817D2-9E86-1078-1F76-703DC002EF41"
    static let kBLE_Characteristic_uuid_1 = "445817D2-9E86-1078-1F76-703DC002EF42"
//    static let kBLE_Characteristic_uuid_1 = "445817d2-9e86-4216-8054-703dc002ef42"
//    static let kBLEService_UUID = "0000180f-0000-1000-8000-00805f9b34fb"
//    static let kBLE_Characteristic_uuid_1 = ""
    
//    static let kBLEService_UUID = "0000180f-0000-1000-8000-00805f9b34fb"
//    static let kBLE_Characteristic_uuid_1 = "00002a19-0000-1000-8000-00805f9b34fb"
//    static let kBLE_Characteristic_uuid_1 = "2A6E"

    static let BLEService_UUID = CBUUID(string: kBLEService_UUID)
    static let BLE_Characteristic_uuid_1 = CBUUID(string: kBLE_Characteristic_uuid_1)// test characteristics 1
//    static let BLE_Characteristic_uuid_2 = CBUUID(string: kBLE_Characteristic_uuid_2)// test characteristics 1
//    static let BLE_Characteristic_uuid_Tx = CBUUID(string: kBLE_Characteristic_uuid_Tx)//(Property = Write without response)
//    static let BLE_Characteristic_uuid_Rx = CBUUID(string: kBLE_Characteristic_uuid_Rx)// (Property = Read/Notify)

}
