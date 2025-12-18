//
//  CBUUIDs.swift
//  Health
//
//  Created by Yiyang Wang on 3/31/24.
//

import Foundation
import CoreBluetooth

struct CBUUIDs{
    
    static let kBLEService_UUID_1 = "445817D2-9E86-1078-1F76-703DC002EF41"
    static let kBLE_Characteristic_uuid_1 = "445817D2-9E86-1078-1F76-703DC002EF42"
    
    static let kBLEService_UUID_2 = "ec285bd7-170d-474a-b3ed-10a81fbed245"
    static let kBLE_Characteristic_uuid_2 = "ec285bd7-170d-474a-b3ed-10a81fbed246"
    
    static let kBLEService_UUID_3 = "7aec06dc-8a36-4a9a-ba8b-117994bf9fe8"
    static let kBLE_Characteristic_uuid_3 = "7aec06dc-8a36-4a9a-ba8b-117994bf9fe9"
    
    static let kBLEService_UUID_4 = "9e3dde22-a396-447b-958b-7081736f6f80"
    static let kBLE_Characteristic_uuid_4 = "9e3dde22-a396-447b-958b-7081736f6f81"
    
    static let kBLEService_UUID_5 = "156fed8f-a95f-450e-a221-d325e8cfd887"
    static let kBLE_Characteristic_uuid_5 = "156fed8f-a95f-450e-a221-d325e8cfd888"
    
    static let kBLEService_UUID_6 = "445817D2-9E86-1078-1F76-703DC002EF41"
    static let kBLE_Characteristic_uuid_6 = "445817D2-9E86-1078-1F76-703DC002EF42"
    
    static let kBLEService_UUID_7 = "bae200a8-b34a-474b-af0f-958ef29829e3"
    static let kBLE_Characteristic_uuid_7 = "bae200a8-b34a-474b-af0f-958ef29829e4"
    
    static let kBLEService_UUID_8 = "4b71fe6d-b806-4ca6-95ac-619f132c4152"
    static let kBLE_Characteristic_uuid_8 = "4b71fe6d-b806-4ca6-95ac-619f132c4153"
    
    static let kBLEService_UUID_9 = "cfda89b1-513b-43b9-8a82-b76a2fc22771"
    static let kBLE_Characteristic_uuid_9 = "cfda89b1-513b-43b9-8a82-b76a2fc22772"
    
    static let kBLEService_UUID_10 = "7ad57e68-316f-41e8-b0ef-069fa77648b1"
    static let kBLE_Characteristic_uuid_10 = "7ad57e68-316f-41e8-b0ef-069fa77648b2"

    static let BLEService_UUIDs: [CBUUID] = [
        CBUUID(string: kBLEService_UUID_1),
        CBUUID(string: kBLEService_UUID_2),
        CBUUID(string: kBLEService_UUID_3),
        CBUUID(string: kBLEService_UUID_4),
        CBUUID(string: kBLEService_UUID_5),
        CBUUID(string: kBLEService_UUID_6),
        CBUUID(string: kBLEService_UUID_7),
        CBUUID(string: kBLEService_UUID_8),
        CBUUID(string: kBLEService_UUID_9),
        CBUUID(string: kBLEService_UUID_10)
    ]
    static let BLE_Characteristic_uuids: [CBUUID] = [
        CBUUID(string: kBLE_Characteristic_uuid_1),
        CBUUID(string: kBLE_Characteristic_uuid_2),
        CBUUID(string: kBLE_Characteristic_uuid_3),
        CBUUID(string: kBLE_Characteristic_uuid_4),
        CBUUID(string: kBLE_Characteristic_uuid_5),
        CBUUID(string: kBLE_Characteristic_uuid_6),
        CBUUID(string: kBLE_Characteristic_uuid_7),
        CBUUID(string: kBLE_Characteristic_uuid_8),
        CBUUID(string: kBLE_Characteristic_uuid_9),
        CBUUID(string: kBLE_Characteristic_uuid_10)
    ]
}
