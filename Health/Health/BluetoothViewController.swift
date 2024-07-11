//
//  BluetoothViewController.swift
//  Health
//
//  Created by Yiyang Wang on 2/29/24.
//

import Foundation
import UIKit
import CoreBluetooth

class BluetoothViewController: UIViewController, CBCentralManagerDelegate {
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if (central.state == CBManagerState.poweredOn) {
            print("Power on")
        } else if (central.state == CBManagerState.poweredOff) {
            print("Power off")
        } else if (central.state == CBManagerState.resetting) {
            print("Resetting")
        } else if (central.state == CBManagerState.unauthorized) {
            print("Unauthorized")
        } else if (central.state == CBManagerState.unknown) {
            print("Unknown")
        } else if (central.state == CBManagerState.unsupported) {
            print("Unsupported")
        }
    }
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        title = "Bluetooth Connection"
        view.backgroundColor = .white
        
        let central_manager = CBCentralManager.init(delegate: self, queue: nil, options: nil)
        
        central_manager.scanForPeripherals(withServices: nil)
    }
}
