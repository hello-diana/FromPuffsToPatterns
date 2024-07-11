//
//  HomeViewController.swift
//  Health
//
//  Created by Shilin Wang on 2023/12/21.
//

import FirebaseCore
import FirebaseFirestore
import UIKit
import UserNotifications
import CoreBluetooth
import CoreLocation
import CoreMotion
import HealthKit
import WatchConnectivity

class HomeViewController: UIViewController {
    private var centralManager: CBCentralManager!
    private var puffpacketPeripheral: CBPeripheral!
    
    // placeholder characteristic values
    private var characteristic1: CBCharacteristic!
    private var characteristic2: CBCharacteristic!
    
    
    var number: String = ""
    
    let bleStatus = UILabel()
    let bleConnection = UILabel()
    
    var disconnect = false
    
    var sensorDataLabel = UILabel()
    
    var lastNotification = Int64(0)

    let health_manager = HKHealthStore()

    let manager = CMMotionManager()

    let activity_manager = CMMotionActivityManager()

    let location_manager = CLLocationManager()

    let pedometer = CMPedometer()

    var begin_btn: UIButton!

    var end_btn: UIButton!

    var import_btn: UIButton!
    
    var clear_btn: UIButton!

    var switch_btn: UISwitch!
    
    var ble_conn_btn: UIButton!
    
    var ble_disconn_btn: UIButton!

    var timer: Timer?

    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Data Variables
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/

    private var rotation_rate: CMRotationRate?

    private var magnetic_field: CMMagneticField?

    private var acceleration: CMAcceleration?

    private var pedometer_data: CMPedometerData?

    private var coordinate: CLLocationCoordinate2D = .init(latitude: 0, longitude: 0)

    private var activity_status = 0

    private var heart_rate = 0.0

    private var electrodermal = 0.0

    private var timestamp: Int64 = 0
    
    private var prev_timestamp: Int64 = 0
    
    private var prev_bluetooth_timestamp: Int64 = 0

    var db = Firestore.firestore()

    var ref: DocumentReference?

    private var first_enter = false
    
    var watchSessionUrl: URL!

    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.db = Firestore.firestore()

        // Request User Authorization
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            if granted {
            } else {
            }
        }
        UNUserNotificationCenter.current().delegate = self
        scheduleDailyNotifications()
        
        title = "Participant ID #" + number
        view.backgroundColor = .white
        navigationItem.hidesBackButton = true
        
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }

        let containerView = UIView()
        view.addSubview(containerView)
        containerView.translatesAutoresizingMaskIntoConstraints = false

        let push_btn = UIButton(type: .custom)
        setupButton(push_btn, title: "Survey", action: #selector(configPushEvent))
        containerView.addSubview(push_btn)
        push_btn.translatesAutoresizingMaskIntoConstraints = false

        let calendar_btn = UIButton(type: .custom)
        setupButton(calendar_btn, title: "Calendar", action: #selector(configCalendarEvent))
        containerView.addSubview(calendar_btn)
        calendar_btn.translatesAutoresizingMaskIntoConstraints = false
        
        bleStatus.text = "BLE Status: "
        bleStatus.textAlignment = .left
        containerView.addSubview(bleStatus)
        bleStatus.translatesAutoresizingMaskIntoConstraints = false
        
        bleConnection.text = "Not Initiated"
        bleConnection.textAlignment = .left
        containerView.addSubview(bleConnection)
        bleConnection.translatesAutoresizingMaskIntoConstraints = false
        
        sensorDataLabel.text = "Sensor Data: "
        sensorDataLabel.textAlignment = .left
        containerView.addSubview(sensorDataLabel)
        sensorDataLabel.translatesAutoresizingMaskIntoConstraints = false
        
        switch_btn = UISwitch(frame: CGRectMake(100, 100, 0, 0))
        switch_btn.isOn = false
        switch_btn.addTarget(self, action: #selector(configSwitchEvent(_:)), for: .valueChanged)
        containerView.addSubview(switch_btn)
        switch_btn.translatesAutoresizingMaskIntoConstraints = false
        
        import_btn = UIButton(type: .custom)
        setupButton(import_btn, title: "Export Data", action: #selector(config))
        containerView.addSubview(import_btn)
        import_btn.translatesAutoresizingMaskIntoConstraints = false
        
        clear_btn = UIButton(type: .custom)
        setupButton(clear_btn, title: "Clear Data", action: #selector(clearDatabasesDirectory))
        containerView.addSubview(clear_btn)
        clear_btn.translatesAutoresizingMaskIntoConstraints = false
        
        ble_conn_btn = UIButton(type: .custom)
        setupButton(ble_conn_btn, title: "BLE Connect", action: #selector(configBleConnect))
        containerView.addSubview(ble_conn_btn)
        ble_conn_btn.translatesAutoresizingMaskIntoConstraints = false
        
        ble_disconn_btn = UIButton(type: .custom)
        setupButton(ble_disconn_btn, title: "BLE Disconnect", action: #selector(configBleDisconnect))
        containerView.addSubview(ble_disconn_btn)
        ble_disconn_btn.translatesAutoresizingMaskIntoConstraints = false
        
        // Constraints for Container View
        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            containerView.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.8),
            containerView.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.6), // Adjust this as needed
        ])
        
        NSLayoutConstraint.activate([
            sensorDataLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 10),
            sensorDataLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            sensorDataLabel.heightAnchor.constraint(equalToConstant: 44),
            sensorDataLabel.widthAnchor.constraint(equalToConstant: 100),
        ])
        
        NSLayoutConstraint.activate([
            switch_btn.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            switch_btn.leadingAnchor.constraint(equalTo: sensorDataLabel.trailingAnchor, constant: 50),
        ])
        
        NSLayoutConstraint.activate([
            import_btn.topAnchor.constraint(equalTo: sensorDataLabel.bottomAnchor, constant: 20),
            import_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            import_btn.heightAnchor.constraint(equalToConstant: 44),
            import_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
        ])
        
        NSLayoutConstraint.activate([
            clear_btn.topAnchor.constraint(equalTo: import_btn.bottomAnchor, constant: 20),
            clear_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            clear_btn.heightAnchor.constraint(equalToConstant: 44),
            clear_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
        ])
        
        NSLayoutConstraint.activate([
            calendar_btn.topAnchor.constraint(equalTo: clear_btn.bottomAnchor, constant: 20),
            calendar_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            calendar_btn.heightAnchor.constraint(equalToConstant: 44),
            calendar_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        NSLayoutConstraint.activate([
            push_btn.topAnchor.constraint(equalTo: clear_btn.bottomAnchor, constant: 20),
            push_btn.leadingAnchor.constraint(equalTo: calendar_btn.trailingAnchor, constant: 20),
            push_btn.heightAnchor.constraint(equalToConstant: 44),
            push_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        
        NSLayoutConstraint.activate([
            bleStatus.topAnchor.constraint(equalTo: calendar_btn.bottomAnchor, constant: 50),
            bleStatus.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            bleStatus.heightAnchor.constraint(equalToConstant: 44),
            bleStatus.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
        ])
        
        NSLayoutConstraint.activate([
            bleConnection.topAnchor.constraint(equalTo: bleStatus.bottomAnchor),
            bleConnection.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            bleConnection.heightAnchor.constraint(equalToConstant: 44),
            bleConnection.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
        ])
        
        NSLayoutConstraint.activate([
            ble_conn_btn.topAnchor.constraint(equalTo: bleConnection.bottomAnchor, constant: 20),
            ble_conn_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
            ble_conn_btn.heightAnchor.constraint(equalToConstant: 44),
            ble_conn_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        NSLayoutConstraint.activate([
            ble_disconn_btn.topAnchor.constraint(equalTo: bleConnection.bottomAnchor, constant: 20),
            ble_disconn_btn.leadingAnchor.constraint(equalTo: ble_conn_btn.trailingAnchor, constant: 20),
            ble_disconn_btn.heightAnchor.constraint(equalToConstant: 44),
            ble_disconn_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])


        func setupButton(_ button: UIButton, title: String, action: Selector) {
            button.setTitle(title, for: .normal)
            button.titleLabel?.numberOfLines = 0
            button.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: .medium)
            button.backgroundColor = .systemBlue
            button.setTitleColor(.white, for: .normal)
            button.layer.cornerRadius = 8.0
            button.addTarget(self, action: action, for: .touchUpInside)
        }
        
        // Manager
        centralManager = CBCentralManager(delegate: self, queue: nil)
        
        let flag = UserDefaults().bool(forKey: "switch")
        if flag == true {
            switch_btn.isOn = true
            configBeginEvent()
        }
    }
    
    deinit {
        print("=======")
    }
    
    private func scheduleDailyNotifications() {
        let notificationTimes = [
            createNotificationTime(hour: 9, minute: 0),   // 9:00 AM
            createNotificationTime(hour: 12, minute: 0),  // 12:00 PM
            createNotificationTime(hour: 15, minute: 0),  // 3:00 PM
            createNotificationTime(hour: 18, minute: 0)   // 6:00 PM
        ]

        for time in notificationTimes {
            scheduleNotification(at: time)
        }
    }

    private func createNotificationTime(hour: Int, minute: Int) -> DateComponents {
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        return dateComponents
    }

    private func scheduleNotification(at dateComponents: DateComponents) {
        let content = UNMutableNotificationContent()
        content.title = "To-Do: Complete survey"
        content.body = "Please click me to start a short 1-min survey!"
        content.sound = UNNotificationSound.default

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)

        let identifier = "LocalNotification-\(dateComponents.hour!)-\(dateComponents.minute!)"
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error.localizedDescription)")
            } else {
                print("Notification scheduled for \(dateComponents.hour!):\(dateComponents.minute!)")
            }
        }
    }
    
    func startScanning() -> Void {
      // Start Scanning
        print("Start scanning...")
        centralManager?.scanForPeripherals(withServices: [CBUUIDs.BLEService_UUID])
        bleConnection.text = "Scanning..."
        disconnect = false
    }
    
    @objc func configBleConnect() {
        startScanning()
    }
    
    func stopScanning() -> Void {
        centralManager?.stopScan()
        print("Stopped scanning")
    }
    
    func connectToDevice() -> Void {
        print("Connecting to device...")
      centralManager?.connect(puffpacketPeripheral!, options: nil)
    }
    
    func disconnectFromDevice () {
        stopScanning()
        bleConnection.text = "Stopped Scanning"
        disconnect = true
        if puffpacketPeripheral != nil {
            centralManager?.cancelPeripheralConnection(puffpacketPeripheral!)
            print("BLE Status: " + puffpacketPeripheral.name! + " disconnected")
            bleConnection.text = puffpacketPeripheral.name! + " disconnected"
        }
     }
    
    @objc func configBleDisconnect() {
        disconnectFromDevice()
    }
    

    @objc func configPushEvent() {
        let content = UNMutableNotificationContent()
        content.title = "To-Do: Complete survey"
        content.body = "Please click me to start a short 1-min survey!"
        content.sound = UNNotificationSound.default
        

        // Setting Trigger Conditions
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: CGFLOAT_MIN, repeats: false)

        // Creating a Local Message Push Request
        let request = UNNotificationRequest(identifier: "LocalNotification", content: content, trigger: trigger)

        // Adding Local Message Push Requests to Notification Center
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to add local message push: \(error.localizedDescription)")
            } else {
                print("Local message push added successfully")
            }
        }
    }

    @objc func configCalendarEvent() {
        let events = Utils.calendarInfoEvent()


        var ref: DocumentReference?

        let table_name = "hk_calendar_table_" + number

        upload()

        func upload() {
            let group = DispatchGroup()
            var error = false

            /// 上传至 firebase
            for event in events {
                group.enter()
                DispatchQueue.global().async(group: group) {
                    ref = self.db.collection(table_name).addDocument(data: [
                        "title": event.title,
                        "start_date": event.start_date,
                        "end_date": event.end_date,
                        "location": event.location,
                        "latitude": event.latitude,
                        "longitude": event.longitude

                    ]) { err in
                        if let err = err {
                            print("Error adding document: \(err)")
                            error = true
                        } else {
                            print("Document added with ID: \(ref?.documentID ?? "")")
                        }

                        group.leave()
                    }
                }
            }

            group.notify(queue: DispatchQueue.main) {
                if events.count == 0 {
                    let alert = UIAlertController(title: "Notice", message: "There is no calendar event for today.", preferredStyle: .alert)
                    let action = UIAlertAction(title: "Close", style: .cancel) { _ in
                        self.dismiss(animated: true)
                    }
                    alert.addAction(action)
                    self.present(alert, animated: true, completion: nil)
                } else if error == false {
                    let alert = UIAlertController(title: "Notice", message: "Calendar events have been uploaded successfully.", preferredStyle: .alert)
                    let action = UIAlertAction(title: "Close", style: .cancel) { _ in
                        self.dismiss(animated: true)
                    }
                    alert.addAction(action)
                    self.present(alert, animated: true, completion: nil)
                } else if error == true {
                    let alert = UIAlertController(title: "Notice", message: "error", preferredStyle: .alert)
                    let action = UIAlertAction(title: "Close", style: .cancel) { _ in
                        self.dismiss(animated: true)
                    }
                    alert.addAction(action)
                    self.present(alert, animated: true, completion: nil)
                }
//                if (self.switch_btn.isOn == false) {
//                    self.db.terminate()
//                }
            }
        }
    }
    
    func uploadBluetoothEvents(decimalCurrentVal: Decimal, touchVal: Int) {

        var ref: DocumentReference?

        let table_name = "hk_bluetooth_table_" + number
        print("Table name \(table_name)")
        
        let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        
        ref = self.db.collection(table_name).addDocument(data: [
            "current": decimalCurrentVal,
            "touch": touchVal,
            "timestamp": timestamp,
            "timestamp_diff": timestamp - prev_bluetooth_timestamp
        ]) { [weak self] err in
            if let err = err {
                print("Error adding document: \(err)")
            } else {
                print("Document added with ID: \(ref?.documentID ?? "")")
            }
        }
        
        /// 获取数据库存储路径
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("Unable to access documents directory")
        }

        let url = documents.appendingPathComponent("db.sqlite")
        let fmdb = FMDatabase(url: url)

        if !fmdb.open() {
            fatalError("Unable to open database")
        }

        if !fmdb.executeStatements("CREATE TABLE IF NOT EXISTS \(table_name) (id INTEGER PRIMARY KEY AUTOINCREMENT, current INT, touch CHAR, timestamp INT, timestamp_diff INT)") {
            fatalError("Unable to create table")
        }
        
        print("Database table opened")

        // Begin Transaction
        fmdb.beginTransaction()
        
        let timestamp_diff = timestamp - prev_bluetooth_timestamp
        
        do {
            // SQL statement to insert the data
            let sql = "INSERT INTO \(table_name) (current, touch, timestamp, timestamp_diff) VALUES (?, ?, ?, ?)"

            let arr = [decimalCurrentVal, touchVal, timestamp, timestamp_diff] as [Any]

            try fmdb.executeUpdate(sql, values: arr)

            // Commit Transaction
            fmdb.commit()
            
            prev_bluetooth_timestamp = timestamp
        } catch {
            // Roll Back Transaction when Error
            fmdb.rollback()
            print("Error: \(error)")
        }

        // Close DB Connection
        fmdb.close()
    }
    
    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)

        if switch_btn.isOn == true && first_enter == true {
            configEndEvent()
//            self.db.terminate()
        }

        first_enter = !first_enter
    }
    
    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Click Event
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/

    @objc func configSwitchEvent(_ send: UISwitch) {
        if send.isOn == true {
            configBeginEvent()
        } else {
            configEndEvent()
        }

        // Setting the flag after the switch is turned on for the first time
        let flag = UserDefaults().bool(forKey: "switch")
        if flag == false {
            UserDefaults().set(true, forKey: "switch")
        }
    }

    @objc func configBeginEvent() {
        // Obtaining Health Data
        configHealthManager()

        // Obtaining the current device activity status
        configCMMotionActivityManager()

        // Obtaining Gyroscope Data
        configGyro()

        // Obtaining Magnetometer Data
        configMagnetometer()

        // Obtaining Accelerometer Data
        configAccelerometer()

        // Obtaining Location Data
        configLocation()

        // Obtaining Pedometer Data
        // Currently acquired data is the system automatic update data, need to walk a bit to display the data
        configPedometer()

        timer = Timer(timeInterval: 0.05, target: self, selector: #selector(configSave), userInfo: nil, repeats: true)
        RunLoop.current.add(timer!, forMode: RunLoop.Mode.default)
    }

    @objc func configEndEvent() {
        activity_manager.stopActivityUpdates()
        manager.stopGyroUpdates()
        manager.stopMagnetometerUpdates()
        manager.stopAccelerometerUpdates()
        location_manager.stopUpdatingLocation()
        pedometer.stopUpdates()

        timer?.invalidate()
    }

    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Private Methods
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/

    private func configHealthManager() {
        let flag = HKHealthStore.isHealthDataAvailable()
        guard flag else {
            /// Devices that do not support HealthKit framework access
            return
        }

        var types: Set<HKSampleType>!
        if #available(iOS 16.0, *) {
            types = Set([
                HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!, // electrodermalActivity
                HKObjectType.quantityType(forIdentifier: .heartRate)!, // heartRate
//                HKObjectType.quantityType(forIdentifier: .appleSleepingWristTemperature)!, // appleSleepingWristTemperature
            ])
        } else {
            types = Set([
                HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!, // electrodermalActivity
                HKObjectType.quantityType(forIdentifier: .heartRate)!, // heartRate
            ])
        }
        /// Write permissions to be obtained
        let share: Set = types

        /// Read permissions to be obtained
        let read: Set = Set([
            HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!,
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
        ])

        health_manager.requestAuthorization(toShare: share, read: read) { success, _ in
            if success {
            } else {
            }
        }
    }

    private func configCMMotionActivityManager() {
        guard CMMotionActivityManager.isActivityAvailable() else {
            // Device unavailable
            return
        }

        activity_manager.startActivityUpdates(to: OperationQueue.current!) { activity in
            if let activity = activity {
                if activity.stationary {
                    // Stationary
                    self.activity_status = 1
                } else if activity.walking {
                    // Walking
                    self.activity_status = 2
                } else if activity.running {
                    // Running
                    self.activity_status = 3
                } else if activity.automotive {
                    // Automotive
                    self.activity_status = 4
                } else if activity.cycling {
                    // Cycling
                    self.activity_status = 5
                } else if activity.unknown {
                    // Unknown
                    self.activity_status = 0
                }
            }
        }
    }

    private func configGyro() {
        guard manager.isGyroAvailable else {
            // Gyroscope is not available
            return
        }
        // 0.05 is a relatively fast frequency and should be more performance intensive if used for a long period of time。
        manager.accelerometerUpdateInterval = 0.05
        manager.startGyroUpdates(to: OperationQueue.current!) { data, _ in
            self.rotation_rate = data?.rotationRate
        }
    }

    private func configMagnetometer() {
        guard manager.isMagnetometerAvailable else {
            // Magnetometer is not available
            return
        }

        manager.startMagnetometerUpdates(to: OperationQueue.current!) { data, _ in
            self.magnetic_field = data?.magneticField
        }
    }

    private func configAccelerometer() {
        guard manager.isAccelerometerAvailable else {
            // Accelerometer is not available
            return
        }

        manager.startAccelerometerUpdates(to: OperationQueue.current!) { data, _ in
            self.acceleration = data?.acceleration
        }
    }

    private func configLocation() {
        location_manager.delegate = self
        location_manager.distanceFilter = kCLDistanceFilterNone
        location_manager.desiredAccuracy = kCLLocationAccuracyBest
        location_manager.pausesLocationUpdatesAutomatically = false
        location_manager.allowsBackgroundLocationUpdates = true

        guard CLLocationManager.locationServicesEnabled() else {
            // Location service is not enabled
            return
        }

        // No location authorization
        if CLLocationManager.authorizationStatus() == .notDetermined {
            location_manager.requestWhenInUseAuthorization()
        } else if CLLocationManager.authorizationStatus() == .authorizedWhenInUse {
            location_manager.startUpdatingLocation()
        }
    }

    private func configPedometer() {
        guard CMPedometer.isStepCountingAvailable() else {
            // Step Counting is not available
            return
        }

        pedometer.startUpdates(from: Date()) { data, _ in
            self.pedometer_data = data
        }
    }
}

extension HomeViewController: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.alert, .sound])
    }
    
    // Notification response handling method
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        if let url = URL(string: "https://gatech.co1.qualtrics.com/jfe/form/SV_5vZHUAiemX2wgo6") {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }

        completionHandler()
    }
}

// MARK: - CBCentralManagerDelegate
// A protocol that provides updates for the discovery and management of peripheral devices.
extension HomeViewController: CBCentralManagerDelegate {

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    
     switch central.state {
          case .poweredOff:
              print("Is Powered Off.")
          case .poweredOn:
              print("Is Powered On.")
//              startScanning()
          case .unsupported:
              print("Is Unsupported.")
          case .unauthorized:
          print("Is Unauthorized.")
          case .unknown:
              print("Unknown")
          case .resetting:
              print("Resetting")
          @unknown default:
            print("Error")
          }
  }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,advertisementData: [String : Any], rssi RSSI: NSNumber) {
        
//        if (peripheral.name == "WHB_BLE_Test") {
            
            print("Peripheral Discovered: \(peripheral)")
            print("Peripheral name: \(peripheral.name)")
            print ("Advertisement Data : \(advertisementData)")
            
            puffpacketPeripheral = peripheral

            puffpacketPeripheral.delegate = self
            
            centralManager?.connect(puffpacketPeripheral!, options: nil)
            
            print("Puffpacket connected.")
//        }
        
    }
    
    // MARK: - Connect
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        bleConnection.text = peripheral.name! + " Connected"
        stopScanning()
        puffpacketPeripheral.discoverServices(nil)
    }
    
    
    // MARK: - Check if disconnected
    func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: (any Error)?
    ) {
        print("Disconnected", peripheral.state)
        bleConnection.text = peripheral.name! + " Disconnected"
        if (peripheral == puffpacketPeripheral && !disconnect) {
            
            startScanning()

        }
    }

}

// MARK: - CBPeripheralDelegate
// A protocol that provides updates on the use of a peripheral’s services.
extension HomeViewController: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
            print("*******************************************************")

            if ((error) != nil) {
                print("Error discovering services: \(error!.localizedDescription)")
                return
            }
            guard let services = peripheral.services else {
                return
            }
            //We need to discover the all characteristic
            for service in services {
                peripheral.discoverCharacteristics(nil, for: service)
            }
            print("Discovered Services: \(services)")
        }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
           
          guard let characteristics = service.characteristics else {
              return
          }

          print("Found \(characteristics.count) characteristics.")

          for characteristic in characteristics {
              print("Characteristic: \(characteristic)")
              

            if characteristic.uuid.isEqual(CBUUIDs.BLE_Characteristic_uuid_1)  {

              characteristic1 = characteristic

              peripheral.setNotifyValue(true, for: characteristic1!)
              peripheral.readValue(for: characteristic)

              print("Characteristic 1: \(characteristic1.uuid)")
            }

//            if characteristic.uuid.isEqual(CBUUIDs.BLE_Characteristic_uuid_2){
//              
//              characteristic2 = characteristic
//                
//                peripheral.setNotifyValue(true, for: characteristic2!)
//                peripheral.readValue(for: characteristic)
//              
//              print("Characteristic 2: \(characteristic2.uuid)")
//            }
          }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {

//          var characteristicASCIIValue = NSString()

//          guard characteristic == characteristic1,
        
        let  currentTime = Int64(Date().timeIntervalSince1970 * 1000)
        if (currentTime - lastNotification > 3600000) {
            configPushEvent()
            lastNotification = currentTime
        }

        let characteristicValue = [UInt8](characteristic.value!)
        
        func toBinaryString(_ byte: UInt8) -> String {
            var binaryString = String(byte, radix: 2)
            while binaryString.count < 8 {
                binaryString = "0" + binaryString
            }
            return binaryString
        }

        var bitString = ""
        // Convert each byte in the array to binary and append it to the bitString
        characteristicValue.forEach { byte in
            print(toBinaryString(byte))
            bitString += toBinaryString(byte)
        }
        print("Bit string received: \(bitString)")

        // Check if the bit string is 16 bits long (4 bytes)
        if bitString.count == 16 {
            // Get the first 8 bits and last 8 bits
            let first8Bits = bitString.prefix(8)
            let last8Bits = bitString.suffix(8)

            // Create a new bit string with the last 8 bits first, followed by the rest, excluding the initial first 8 bits
            let modifiedBitString = last8Bits + first8Bits
            print("Modified bit string: \(modifiedBitString)")

            // Detect the last bit as the touch value
            let touchValue = Int(String(modifiedBitString.last!))!

            // Process the other bits (first 127 bits)
            var currentBits = modifiedBitString.dropLast()

            // Determine the bit to add based on the first bit
            let firstBit = currentBits.first!
            let additionalBit = firstBit == "1" ? "1" : "0"

            // Add the additional bit to make it a 16-bit value
            currentBits = additionalBit + currentBits
            
            // Convert the modified 16-bit value to an Int
            var currentValue = Int(currentBits, radix: 2)!
            
            if (firstBit == "1") {
//                // Invert the bits
//                let invertedBitsString = currentBits.map { $0 == "0" ? "1" : "0" }.joined()
//
//                // Convert the inverted string to an integer
//                var invertedBitsValue = Int(invertedBitsString, radix: 2)!
//
//                // Add 1 to the inverted value to get the two's complement
//                let twosComplementValue = invertedBitsValue + 1
                
                currentValue = 0
            }
            
            // Current value in milliwatts. Vin * Vref / 2 ^ (Resolution of ADC)
            let currentInWatt = Decimal(3.3) * Decimal(currentValue) / pow(Decimal(2), 14)

            print("Touch value: \(touchValue)")
            print("Current value: \(currentValue)")
            print("Current value in watt: \(currentInWatt)")
            
            uploadBluetoothEvents(decimalCurrentVal: currentInWatt, touchVal: touchValue)
        } else {
            print("The bit string is not long enough to perform the operation.")
        }
    }
}

extension HomeViewController: CBPeripheralManagerDelegate {

  func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
    switch peripheral.state {
    case .poweredOn:
        print("Peripheral Is Powered On.")
    case .unsupported:
        print("Peripheral Is Unsupported.")
    case .unauthorized:
    print("Peripheral Is Unauthorized.")
    case .unknown:
        print("Peripheral Unknown")
    case .resetting:
        print("Peripheral Resetting")
    case .poweredOff:
      print("Peripheral Is Powered Off.")
    @unknown default:
      print("Error")
    }
  }
}

extension HomeViewController {
    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Obtaining Health Data
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/

    private func configHeartRateInfo() {
        /// Filtering conditions of the data, using the date as an example (currently 30 seconds ago as a reference, the actual acquisition of data to be analyzed specifically)
        let start = Calendar.current.date(byAdding: .second, value: -1, to: Date())
        let end = Date() /// Current Date
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictEndDate)

        let query = HKSampleQuery(sampleType: HKObjectType.quantityType(forIdentifier: .heartRate)!, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, arrs, error in

            guard error == nil else {
                /// Error
                return
            }

            if let arrs = arrs {
                for sample in arrs {
                    if let obj = sample as? HKQuantitySample {
                        /// heart_rate count/min
                        let heart_rate = obj.quantity.doubleValue(for: HKUnit(from: "count/min"))
                        self.heart_rate = heart_rate
                    }
                }
            } else {
                self.heart_rate = 0.0
            }
        }

        health_manager.execute(query)
    }

    private func configElectrodermalActivityInfo() {
        /// Filtering conditions of the data, using the date as an example (currently 30 seconds ago as a reference, the actual acquisition of data to be analyzed specifically)
        let start = Calendar.current.date(byAdding: .second, value: -1, to: Date())
        let end = Date() /// Current Date
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictEndDate)

        let query = HKSampleQuery(sampleType: HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, arrs, error in

            guard error == nil else {
                /// Error
                return
            }

            if let arrs = arrs {
                for sample in arrs {
                    if let obj = sample as? HKQuantitySample {
                        /// electrodermal  / mcS
                        let electrodermal = obj.quantity.doubleValue(for: HKUnit(from: "mcS"))
                        self.electrodermal = electrodermal
                    }
                }
            } else {
                self.electrodermal = 0.0
            }
        }

        health_manager.execute(query)
    }
}

extension HomeViewController {
    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Save Data
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/
    
    @objc private func clearDatabasesDirectory() {
        let alert = UIAlertController(title: "Confirm Clear Data", message: "Are you sure you want to clear all data? This action cannot be undone.", preferredStyle: .alert)
        
        let clearAction = UIAlertAction(title: "Clear", style: .destructive) { _ in
            guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                fatalError("Unable to access documents directory")
            }

            do {
                let fileURLs = try FileManager.default.contentsOfDirectory(at: documents, includingPropertiesForKeys: nil)
                for fileURL in fileURLs {
                    try FileManager.default.removeItem(at: fileURL)
                }
                print("All files cleared from documents directory")
            } catch {
                print("Error clearing documents directory: \(error)")
            }
        }
        
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        
        alert.addAction(clearAction)
        alert.addAction(cancelAction)
        
        present(alert, animated: true, completion: nil)
    }

    @objc private func configSave() {
        configHeartRateInfo()

        configElectrodermalActivityInfo()

        let table_name = "motion_table_" + number

        timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        
        if (prev_timestamp == 0) {
            prev_timestamp = timestamp
        }
        
        let timestamp_diff = timestamp - prev_timestamp

        /// 上传至 firebase
        do {
            // Break the data dictionary into smaller parts
            let rotationData: [String: Any] = [
                "rotation_rate_x": rotation_rate?.x ?? 0,
                "rotation_rate_y": rotation_rate?.y ?? 0,
                "rotation_rate_z": rotation_rate?.z ?? 0
            ]
            
            let magneticFieldData: [String: Any] = [
                "magnetic_field_x": magnetic_field?.x ?? 0,
                "magnetic_field_y": magnetic_field?.y ?? 0,
                "magnetic_field_z": magnetic_field?.z ?? 0
            ]
            
            let accelerationData: [String: Any] = [
                "acceleration_x": acceleration?.x ?? 0,
                "acceleration_y": acceleration?.y ?? 0,
                "acceleration_z": acceleration?.z ?? 0
            ]
            
            let pedometerData: [String: Any] = [
                "counts": pedometer_data?.numberOfSteps ?? 0,
                "distance": pedometer_data?.distance ?? 0,
                "floors_ascended": pedometer_data?.floorsAscended ?? 0,
                "floors_descended": pedometer_data?.floorsDescended ?? 0,
                "current_pace": pedometer_data?.currentPace ?? 0,
                "current_cadence": pedometer_data?.currentCadence ?? 0,
                "average_active_pace": pedometer_data?.averageActivePace ?? 0
            ]
            
            let locationData: [String: Any] = [
                "longitude": coordinate.longitude,
                "latitude": coordinate.latitude
            ]
            
            let otherData: [String: Any] = [
                "activity_status": activity_status,
                "heart_rate": heart_rate,
                "electrodermal": electrodermal,
                "timestamp": timestamp
            ]
            
            // Combine all parts into one dictionary
            var data: [String: Any] = [:]
            data.merge(rotationData) { (_, new) in new }
            data.merge(magneticFieldData) { (_, new) in new }
            data.merge(accelerationData) { (_, new) in new }
            data.merge(pedometerData) { (_, new) in new }
            data.merge(locationData) { (_, new) in new }
            data.merge(otherData) { (_, new) in new }
            
            // Add document to collection
            let ref = self.db.collection(table_name).addDocument(data: data)
            print("Document added with ID: \(ref.documentID)")
        } catch {
            print("Error adding document: \(error)")
        }
//        ref = self.db.collection(table_name).addDocument(data: [
//            "activity_status": activity_status,
//            "rotation_rate_x": rotation_rate?.x ?? 0,
//            "rotation_rate_y": rotation_rate?.y ?? 0,
//            "rotation_rate_z": rotation_rate?.z ?? 0,
//            "magnetic_field_x": magnetic_field?.x ?? 0,
//            "magnetic_field_y": magnetic_field?.y ?? 0,
//            "magnetic_field_z": magnetic_field?.z ?? 0,
//            "acceleration_x": acceleration?.x ?? 0,
//            "acceleration_y": acceleration?.y ?? 0,
//            "acceleration_z": acceleration?.z ?? 0,
//            "counts": pedometer_data?.numberOfSteps ?? 0,
//            "distance": pedometer_data?.distance ?? 0,
//            "floors_ascended": pedometer_data?.floorsAscended ?? 0,
//            "floors_descended": pedometer_data?.floorsDescended ?? 0,
//            "current_pace": pedometer_data?.currentPace ?? 0,
//            "current_cadence": pedometer_data?.currentCadence ?? 0,
//            "average_active_pace": pedometer_data?.averageActivePace ?? 0,
//            "longitude": coordinate.longitude,
//            "latitude": coordinate.latitude,
//            "heart_rate": heart_rate,
//            "electrodermal": electrodermal,
//            "timestamp": timestamp,
//        ]) { [weak self] err in
//            if let err = err {
//                print("Error adding document: \(err)")
//            } else {
//                print("Document added with ID: \(self?.ref?.documentID ?? "")")
//            }
//        }

        /// 获取数据库存储路径
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("Unable to access documents directory")
        }

        let url = documents.appendingPathComponent("db.sqlite")
        let fmdb = FMDatabase(url: url)

        if !fmdb.open() {
            fatalError("Unable to open database")
        }

        if !fmdb.executeStatements("CREATE TABLE IF NOT EXISTS \(table_name) (id INTEGER PRIMARY KEY AUTOINCREMENT, activity_status INT, rotation_rate_x DOUBLE, rotation_rate_y DOUBLE, rotation_rate_z DOUBLE, magnetic_field_x DOUBLE, magnetic_field_y DOUBLE, magnetic_field_z DOUBLE, acceleration_x DOUBLE, acceleration_y DOUBLE, acceleration_z DOUBLE, counts DOUBLE, distance DOUBLE, floors_ascended DOUBLE, floors_descended DOUBLE, current_pace DOUBLE, current_cadence DOUBLE, average_active_pace DOUBLE, longitude DOUBLE, latitude DOUBLE, heart_rate DOUBLE, electrodermal DOUBLE, timestamp INT, prev_timestamp INT, timestamp_diff INT)") {
            fatalError("Unable to create table")
        }

        // Begin Transaction
        fmdb.beginTransaction()

        do {
            // SQL statement to insert the data
            let sql = "INSERT INTO \(table_name) (activity_status, rotation_rate_x, rotation_rate_y, rotation_rate_z, magnetic_field_x, magnetic_field_y, magnetic_field_z, acceleration_x, acceleration_y, acceleration_z, counts, distance, floors_ascended, floors_descended, current_pace, current_cadence, average_active_pace, longitude, latitude, heart_rate, electrodermal, timestamp, prev_timestamp, timestamp_diff) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"

            let pedometer_data = [pedometer_data?.numberOfSteps ?? 0,
                                  pedometer_data?.distance ?? 0,
                                  pedometer_data?.floorsAscended ?? 0,
                                  pedometer_data?.floorsDescended ?? 0,
                                  pedometer_data?.currentPace ?? 0,
                                  pedometer_data?.currentCadence ?? 0,
                                  pedometer_data?.averageActivePace ?? 0] as [Any]
            var arr = [activity_status,
                       rotation_rate?.x ?? 0,
                       rotation_rate?.y ?? 0,
                       rotation_rate?.z ?? 0,
                       magnetic_field?.x ?? 0,
                       magnetic_field?.y ?? 0,
                       magnetic_field?.z ?? 0,
                       acceleration?.x ?? 0,
                       acceleration?.y ?? 0,
                       acceleration?.z ?? 0] as [Any]

            arr.append(contentsOf: pedometer_data)
            arr.append(coordinate.longitude)
            arr.append(coordinate.latitude)
            arr.append(heart_rate)
            arr.append(electrodermal)
            arr.append(timestamp)
            arr.append(prev_timestamp)
            arr.append(timestamp_diff)

            try fmdb.executeUpdate(sql, values: arr)

            // Commit Transaction
            fmdb.commit()
            
            prev_timestamp = timestamp
        } catch {
            // Roll Back Transaction when Error
            fmdb.rollback()
            print("Error: \(error)")
        }

        // Close DB Connection
        fmdb.close()
    }

    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Export Clicking Event
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/

    @objc private func config() {
        if switch_btn.isOn == true {
            return
        }
        // timer?.invalidate()
        // configSave()

        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("Unable to access documents directory")
        }

        let url = documents.appendingPathComponent("db.sqlite")

        // Create Sharing Panel
        let activity = UIActivityViewController(activityItems: [url, watchSessionUrl ?? NSNull()], applicationActivities: nil)

        // Present Sharing Panel
        present(activity, animated: true, completion: nil)
    }
}

extension HomeViewController: CLLocationManagerDelegate {
    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Location Manager Method
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse:
            manager.startUpdatingLocation()
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let info = locations.first, info.horizontalAccuracy >= 0 {
            coordinate = info.coordinate
        }
    }
}

extension HomeViewController: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
    }

    func sessionDidBecomeInactive(_ session: WCSession) {
    }

    func sessionDidDeactivate(_ session: WCSession) {
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        // 检查是否收到了传感器数据并进行处理
        
        let rotation_rate_x = message["rotation_rate_x"] as? Double ?? 0.0
        let rotation_rate_y = message["rotation_rate_y"] as? Double ?? 0.0
        let rotation_rate_z = message["rotation_rate_z"] as? Double ?? 0.0

        let gravity_x = message["gravity_x"] as? Double ?? 0.0
        let gravity_y = message["gravity_y"] as? Double ?? 0.0
        let gravity_z = message["gravity_z"] as? Double ?? 0.0

        let pitch = message["pitch"] as? Double ?? 0.0
        let roll = message["roll"] as? Double ?? 0.0
        let yaw = message["yaw"] as? Double ?? 0.0

        let user_acceleration_x = message["user_acceleration_x"] as? Double ?? 0.0
        let user_acceleration_y = message["user_acceleration_y"] as? Double ?? 0.0
        let user_acceleration_z = message["user_acceleration_z"] as? Double ?? 0.0

        let magnetic_field_x = message["magnetic_field_x"] as? Double ?? 0.0
        let magnetic_field_y = message["magnetic_field_y"] as? Double ?? 0.0
        let magnetic_Field_z = message["magnetic_field_z"] as? Double ?? 0.0
        

        let table_name = "hk_watch_table_" + number

        let timestamp = Int64(Date().timeIntervalSince1970 * 1000)

        /// 上传至 firebase
        ref = db.collection(table_name).addDocument(data: [
            "rotation_rate_x": rotation_rate_x,
            "rotation_rate_y": rotation_rate_y,
            "rotation_rate_z": rotation_rate_z,
            "magnetic_field_x": magnetic_field_x,
            "magnetic_field_y": magnetic_field_y,
            "magnetic_field_z": magnetic_Field_z,
            "acceleration_x": user_acceleration_x,
            "acceleration_y": user_acceleration_y,
            "acceleration_z": user_acceleration_z,
            "gravity_x": gravity_x,
            "gravity_y": gravity_y,
            "gravity_z": gravity_z,
            "pitch": pitch,
            "roll": roll,
            "yaw": yaw,
            "timestamp": timestamp,
        ]) { [weak self] err in
            if let err = err {
                print("Error adding document: \(err)")
            } else {
                print("Document added with ID: \(self?.ref?.documentID ?? "")")
            }
        }
    }
    
    func session(_ session: WCSession, didReceive file: WCSessionFile) {
        // Handle incoming file
        let fileURL = file.fileURL
        do {
            let documents = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            let destinationURL = documents.appendingPathComponent(fileURL.lastPathComponent)
            
            watchSessionUrl = destinationURL
            print("Watch session url: ", destinationURL)
            
            if FileManager.default.fileExists(atPath: destinationURL.path) {
                // Option 1: Replace the existing file
                try FileManager.default.removeItem(at: destinationURL)
                print("Existing file removed: \(destinationURL)")
            }
            
            // Option 2: Rename the new file to avoid conflict
            // let destinationURL = documents.appendingPathComponent(UUID().uuidString + "-" + fileURL.lastPathComponent)
            
            try FileManager.default.copyItem(at: fileURL, to: destinationURL)
            print("File received and saved to: \(destinationURL)")
            
            // Process the database file if needed
            processDatabaseFile(at: destinationURL)
        } catch {
            print("Error handling received file: \(error)")
        }
    }
    
    func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: Error?) {
        if let error = error {
            print("File transfer failed: \(error)")
        } else {
            print("File transfer completed successfully")
        }
    }


    private func processDatabaseFile(at url: URL) {
        // Process the SQLite database file as needed
        // For example, open the database and read the data
        let fmdb = FMDatabase(url: url)

        if !fmdb.open() {
            print("Unable to open database")
            return
        }

        do {
            let resultSet = try fmdb.executeQuery("SELECT * FROM motionData", values: nil)
            while resultSet.next() {
                let rotationRateX = resultSet.double(forColumn: "rotationRateX")
                let rotationRateY = resultSet.double(forColumn: "rotationRateY")
                let rotationRateZ = resultSet.double(forColumn: "rotationRateZ")
                
                print("Rotation Rate X: \(rotationRateX), Y: \(rotationRateY), Z: \(rotationRateZ)")
                
                let gravityX = resultSet.double(forColumn: "gravityX")
                let gravityY = resultSet.double(forColumn: "gravityY")
                let gravityZ = resultSet.double(forColumn: "gravityZ")
                
                print("Gravity X: \(gravityX), Y: \(gravityY), Z: \(gravityZ)")
                
                let pitch = resultSet.double(forColumn: "pitch")
                let roll = resultSet.double(forColumn: "roll")
                let yaw = resultSet.double(forColumn: "yaw")
                
                print("Pitch: \(pitch), Roll: \(roll), Yaw: \(yaw)")
                
                let userAccelerationX = resultSet.double(forColumn: "userAccelerationX")
                let userAccelerationY = resultSet.double(forColumn: "userAccelerationY")
                let userAccelerationZ = resultSet.double(forColumn: "userAccelerationZ")
                
                print("User Acceleration X: \(userAccelerationX), Y: \(userAccelerationY), Z: \(userAccelerationZ)")
                
                let magneticFieldX = resultSet.double(forColumn: "magneticFieldX")
                let magneticFieldY = resultSet.double(forColumn: "magneticFieldY")
                let magneticFieldZ = resultSet.double(forColumn: "magneticFieldZ")
                
                print("Magnetic Field X: \(magneticFieldX), Y: \(magneticFieldY), Z: \(magneticFieldZ)")
            }
        } catch {
            print("Failed to query database: \(error)")
        }

        fmdb.close()
    }
}

