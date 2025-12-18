//
//  HomeViewController.swift
//  Health
//
//  Created by Yiyang Wang and Shilin Wang.
//

import FirebaseCore
import FirebaseFirestore
import FirebaseAuth
import FirebaseStorage
import UIKit
import UserNotifications
import CoreBluetooth
import CoreLocation
import CoreMotion
import HealthKit
import WatchConnectivity
import CallKit
import Network
import SwiftUI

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
    
    var puff_btn: UIButton!
    
    var ble_conn_btn: UIButton!
    
    var ble_disconn_btn: UIButton!

    var timer: Timer?
    
    var uploadTimers: [Timer] = []
    
    let uploadTimes = [(hour: 9, minute: 0), (hour: 21, minute: 0)] // Example times: 9 AM, 9 PM
    
    var ema_prompted = 0
    
    var maxRetries = 3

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
    
    private var wristTemperature = 0.0

    private var timestamp: Int64 = 0
    
    private var prev_timestamp: Int64 = 0
    
    private var prev_bluetooth_timestamp: Int64 = 0

    var db = Firestore.firestore()
    
    let storage = Storage.storage()

    var ref: DocumentReference?

    private var first_enter = false
    
    var watchSessionUrl: URL!
    
    var phone_url: URL!
    
    var screen: String!
    
    var on_call: Bool!
    
    var batteryLevel: Float!
    
    var batteryState: UIDevice.BatteryState!
    
    var wifi_connected: Bool!
    
    var mag_x_text = UILabel()
    
    var mag_y_text = UILabel()
    
    var mag_z_text = UILabel()
    
    var acc_x_text = UILabel()
    
    var acc_y_text = UILabel()
    
    var acc_z_text = UILabel()
    
    var gyro_x_text = UILabel()
    
    var gyro_y_text = UILabel()
    
    var gyro_z_text = UILabel()
    
    var touch_text = UILabel()
    
    var currentTime: Int64 = 0
    
    private var realTimePlotView: RealTimePlotView!


    override func viewDidLoad() {
        super.viewDidLoad()
        
        print("View loaded.")
        
        self.db = Firestore.firestore()
        
        currentTime = Int64(Date().timeIntervalSince1970 * 1000)

        // Request User Authorization
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            if granted {
                print("User notification granted.")
            } else {
                print("User notification not granted.")
            }
        }
        UNUserNotificationCenter.current().delegate = self
        
        scheduleDailyNotifications()
        scheduleUploadTasks()
        
        UIDevice.current.isBatteryMonitoringEnabled = true
        
        batteryLevel = UIDevice.current.batteryLevel
        batteryState = UIDevice.current.batteryState
        
        NotificationCenter.default.addObserver(self, selector: #selector(batteryLevelDidChange), name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(batteryStateDidChange), name: UIDevice.batteryStateDidChangeNotification, object: nil)
        
        // Add observers for screen state notifications
        NotificationCenter.default.addObserver(self, selector: #selector(screenDidLock), name: UIApplication.protectedDataWillBecomeUnavailableNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenDidUnlock), name: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil)
        
        self.title = "Participant ID #" + number
        self.navigationController?.navigationBar.titleTextAttributes = [
            .foregroundColor: UIColor.black
        ]
        view.backgroundColor = .white
        navigationItem.hidesBackButton = true
        
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("Unable to access documents directory")
        }

        phone_url = documents.appendingPathComponent("db.sqlite")
        
        print("phone url", phone_url)
        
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
        
        let upload_btn = UIButton(type: .custom)
        setupButton(upload_btn, title: "Upload", action: #selector(startUpload))
        containerView.addSubview(upload_btn)
        upload_btn.translatesAutoresizingMaskIntoConstraints = false
        
        bleStatus.text = "BLE Status"
        bleStatus.textAlignment = .left
        bleStatus.textColor = UIColor.black
        containerView.addSubview(bleStatus)
        bleStatus.translatesAutoresizingMaskIntoConstraints = false
        
        bleConnection.text = "Not Initiated"
        bleConnection.textAlignment = .left
        bleConnection.textColor = UIColor.black
        bleConnection.font = UIFont.systemFont(ofSize: 16)
        containerView.addSubview(bleConnection)
        bleConnection.translatesAutoresizingMaskIntoConstraints = false
        
        mag_x_text.text = "mag_x: none"
        mag_x_text.textAlignment = .left
        mag_x_text.textColor = UIColor.black
        mag_x_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(mag_x_text)
        mag_x_text.translatesAutoresizingMaskIntoConstraints = false
        
        mag_y_text.text = "mag_y: none"
        mag_y_text.textAlignment = .left
        mag_y_text.textColor = UIColor.black
        mag_y_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(mag_y_text)
        mag_y_text.translatesAutoresizingMaskIntoConstraints = false
        
        mag_z_text.text = "mag_z: none"
        mag_z_text.textAlignment = .left
        mag_z_text.textColor = UIColor.black
        mag_z_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(mag_z_text)
        mag_z_text.translatesAutoresizingMaskIntoConstraints = false
        
        acc_x_text.text = "acc_x: none"
        acc_x_text.textAlignment = .left
        acc_x_text.textColor = UIColor.black
        acc_x_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(acc_x_text)
        acc_x_text.translatesAutoresizingMaskIntoConstraints = false
        
        acc_y_text.text = "acc_y: none"
        acc_y_text.textAlignment = .left
        acc_y_text.textColor = UIColor.black
        acc_y_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(acc_y_text)
        acc_y_text.translatesAutoresizingMaskIntoConstraints = false
        
        acc_z_text.text = "acc_z: none"
        acc_z_text.textAlignment = .left
        acc_z_text.textColor = UIColor.black
        acc_z_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(acc_z_text)
        acc_z_text.translatesAutoresizingMaskIntoConstraints = false
        
        gyro_x_text.text = "gyro_x: none"
        gyro_x_text.textAlignment = .left
        gyro_x_text.textColor = UIColor.black
        gyro_x_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(gyro_x_text)
        gyro_x_text.translatesAutoresizingMaskIntoConstraints = false
        
        gyro_y_text.text = "gyro_y: none"
        gyro_y_text.textAlignment = .left
        gyro_y_text.textColor = UIColor.black
        gyro_y_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(gyro_y_text)
        gyro_y_text.translatesAutoresizingMaskIntoConstraints = false
        
        gyro_z_text.text = "gyro_z: none"
        gyro_z_text.textAlignment = .left
        gyro_z_text.textColor = UIColor.black
        gyro_z_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(gyro_z_text)
        gyro_z_text.translatesAutoresizingMaskIntoConstraints = false
        
        touch_text.text = "touch: none"
        touch_text.textAlignment = .left
        touch_text.textColor = UIColor.black
        touch_text.font = UIFont.systemFont(ofSize: 12)
        containerView.addSubview(touch_text)
        touch_text.translatesAutoresizingMaskIntoConstraints = false
        
        sensorDataLabel.text = "Sensor Data: "
        sensorDataLabel.textAlignment = .left
        sensorDataLabel.textColor = UIColor.black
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
        
//        puff_btn = UIButton(type: .custom)
//        setupButton(puff_btn, title: "Record Puff", action: #selector(configPuffRecord))
//        containerView.addSubview(puff_btn)
//        puff_btn.translatesAutoresizingMaskIntoConstraints = false
        
        ble_conn_btn = UIButton(type: .custom)
        setupButton(ble_conn_btn, title: "BLE Connect", action: #selector(configBleConnect))
        containerView.addSubview(ble_conn_btn)
        ble_conn_btn.translatesAutoresizingMaskIntoConstraints = false
        
        ble_disconn_btn = UIButton(type: .custom)
        setupButton(ble_disconn_btn, title: "BLE Disconnect", action: #selector(configBleDisconnect))
        containerView.addSubview(ble_disconn_btn)
        ble_disconn_btn.translatesAutoresizingMaskIntoConstraints = false
        
        ble_conn_btn.isUserInteractionEnabled = true
        ble_disconn_btn.isUserInteractionEnabled = true
        
//        realTimePlotView = RealTimePlotView()
//        let hostingController = UIHostingController(rootView: realTimePlotView)
//        addChild(hostingController)
//        hostingController.view.frame = CGRect(x: 0, y: 0, width: 300, height: 300)
//        view.addSubview(hostingController.view)
//        hostingController.didMove(toParent: self)
//        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        
        // Constraints for Container View
        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            containerView.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.8),
            containerView.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.7), // Adjust this as needed
        ])
    
        
        NSLayoutConstraint.activate([
            sensorDataLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 10),
            sensorDataLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            sensorDataLabel.heightAnchor.constraint(equalToConstant: 44),
            sensorDataLabel.widthAnchor.constraint(equalToConstant: 100),
        ])
        
        NSLayoutConstraint.activate([
            switch_btn.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            switch_btn.leadingAnchor.constraint(equalTo: sensorDataLabel.trailingAnchor, constant: 50),
        ])
        
        NSLayoutConstraint.activate([
            import_btn.topAnchor.constraint(equalTo: sensorDataLabel.bottomAnchor, constant: 16),
            import_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            import_btn.heightAnchor.constraint(equalToConstant: 44),
            import_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
//        NSLayoutConstraint.activate([
//            puff_btn.topAnchor.constraint(equalTo: import_btn.bottomAnchor, constant: 20),
//            puff_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 50),
//            puff_btn.heightAnchor.constraint(equalToConstant: 44),
//            puff_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
//        ])
        
        NSLayoutConstraint.activate([
            clear_btn.topAnchor.constraint(equalTo: sensorDataLabel.bottomAnchor, constant: 16),
            clear_btn.leadingAnchor.constraint(equalTo: import_btn.trailingAnchor, constant: 12),
            clear_btn.heightAnchor.constraint(equalToConstant: 44),
            clear_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        NSLayoutConstraint.activate([
            upload_btn.topAnchor.constraint(equalTo: clear_btn.bottomAnchor, constant: 16),
            upload_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            upload_btn.heightAnchor.constraint(equalToConstant: 44),
            upload_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
        ])
        
        NSLayoutConstraint.activate([
            calendar_btn.topAnchor.constraint(equalTo: upload_btn.bottomAnchor, constant: 16),
            calendar_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            calendar_btn.heightAnchor.constraint(equalToConstant: 44),
            calendar_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        NSLayoutConstraint.activate([
            push_btn.topAnchor.constraint(equalTo: upload_btn.bottomAnchor, constant: 16),
            push_btn.leadingAnchor.constraint(equalTo: calendar_btn.trailingAnchor, constant: 12),
            push_btn.heightAnchor.constraint(equalToConstant: 44),
            push_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        NSLayoutConstraint.activate([
            bleStatus.topAnchor.constraint(equalTo: push_btn.bottomAnchor, constant: 32),
            bleStatus.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            bleStatus.heightAnchor.constraint(equalToConstant: 20),
            bleStatus.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
        ])
        
        NSLayoutConstraint.activate([
            bleConnection.topAnchor.constraint(equalTo: bleStatus.bottomAnchor, constant: 16),
            bleConnection.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            bleConnection.heightAnchor.constraint(equalToConstant: 20),
            bleConnection.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.85),
        ])
        
        NSLayoutConstraint.activate([
            ble_conn_btn.topAnchor.constraint(equalTo: bleConnection.bottomAnchor, constant: 16),
            ble_conn_btn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            ble_conn_btn.heightAnchor.constraint(equalToConstant: 44),
            ble_conn_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        NSLayoutConstraint.activate([
            ble_disconn_btn.topAnchor.constraint(equalTo: bleConnection.bottomAnchor, constant: 16),
            ble_disconn_btn.leadingAnchor.constraint(equalTo: ble_conn_btn.trailingAnchor, constant: 12),
            ble_disconn_btn.heightAnchor.constraint(equalToConstant: 44),
            ble_disconn_btn.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.40),
        ])
        
        NSLayoutConstraint.activate([
            mag_x_text.topAnchor.constraint(equalTo: ble_conn_btn.bottomAnchor, constant: 16),
            mag_x_text.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            mag_x_text.heightAnchor.constraint(equalToConstant: 15),
            mag_x_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            mag_y_text.topAnchor.constraint(equalTo: ble_conn_btn.bottomAnchor, constant: 16),
            mag_y_text.leadingAnchor.constraint(equalTo: mag_x_text.trailingAnchor, constant: 12),
            mag_y_text.heightAnchor.constraint(equalToConstant: 15),
            mag_y_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            mag_z_text.topAnchor.constraint(equalTo: mag_x_text.bottomAnchor, constant: 8),
            mag_z_text.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            mag_z_text.heightAnchor.constraint(equalToConstant: 15),
            mag_z_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            acc_x_text.topAnchor.constraint(equalTo: mag_x_text.bottomAnchor, constant: 8),
            acc_x_text.leadingAnchor.constraint(equalTo: mag_z_text.trailingAnchor, constant: 12),
            acc_x_text.heightAnchor.constraint(equalToConstant: 15),
            acc_x_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            acc_y_text.topAnchor.constraint(equalTo: mag_z_text.bottomAnchor, constant: 8),
            acc_y_text.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            acc_y_text.heightAnchor.constraint(equalToConstant: 15),
            acc_y_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            acc_z_text.topAnchor.constraint(equalTo: mag_z_text.bottomAnchor, constant: 8),
            acc_z_text.leadingAnchor.constraint(equalTo: acc_y_text.trailingAnchor, constant: 12),
            acc_z_text.heightAnchor.constraint(equalToConstant: 15),
            acc_z_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            gyro_x_text.topAnchor.constraint(equalTo: acc_y_text.bottomAnchor, constant: 8),
            gyro_x_text.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            gyro_x_text.heightAnchor.constraint(equalToConstant: 15),
            gyro_x_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            gyro_y_text.topAnchor.constraint(equalTo: acc_y_text.bottomAnchor, constant: 8),
            gyro_y_text.leadingAnchor.constraint(equalTo: gyro_x_text.trailingAnchor, constant: 12),
            gyro_y_text.heightAnchor.constraint(equalToConstant: 15),
            gyro_y_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            gyro_z_text.topAnchor.constraint(equalTo: gyro_x_text.bottomAnchor, constant: 8),
            gyro_z_text.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 48),
            gyro_z_text.heightAnchor.constraint(equalToConstant: 15),
            gyro_z_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
        NSLayoutConstraint.activate([
            touch_text.topAnchor.constraint(equalTo: gyro_x_text.bottomAnchor, constant: 8),
            touch_text.leadingAnchor.constraint(equalTo: gyro_z_text.trailingAnchor, constant: 12),
            touch_text.heightAnchor.constraint(equalToConstant: 15),
            touch_text.widthAnchor.constraint(equalTo: containerView.widthAnchor, multiplier: 0.4),
        ])
        
//        NSLayoutConstraint.activate([
//            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
//            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
//            hostingController.view.heightAnchor.constraint(equalToConstant: 300),
//            hostingController.view.topAnchor.constraint(equalTo: ble_conn_btn.bottomAnchor, constant: 50)
//        ])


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
        
        startScanning()
    }
    
    func updatePlot(magNumber: Int, currentTime: Int64) {
        DataProvider.shared.newData = MagnetometerData.init(time: currentTime, magnetomer: magNumber)
    }
    
    deinit {
        print("=======")
        NotificationCenter.default.removeObserver(self)
    }
    
    func isConnectedToWiFi() -> Bool {

        let monitor = NWPathMonitor()

        return !monitor.currentPath.isExpensive
    }
    
    @objc func batteryLevelDidChange(_ notification: Notification) {
        batteryLevel = UIDevice.current.batteryLevel
        print(batteryLevel as Any)
    }
    
    @objc func batteryStateDidChange(_ notification: Notification) {
        switch batteryState {
            case .unplugged, .unknown:
                // unplugged = 1
                // unknown = 0
                batteryState = UIDevice.current.batteryState
                print("not charging")
            case .charging, .full:
                // charging = 2
                // full = 3
                batteryState = UIDevice.current.batteryState
                print("charging or full")
            case .none:
                batteryState = UIDevice.current.batteryState
                print("none")
            @unknown default:
                batteryState = UIDevice.current.batteryState
                print("other unknown")
        }
    }
    
    private func scheduleDailyNotifications() {
        let notificationTimes = [
            createNotificationTime(hour: 9, minute: 0),   // 9:00 AM
//            createNotificationTime(hour: 12, minute: 0),  // 12:00 PM
//            createNotificationTime(hour: 15, minute: 0),  // 3:00 PM
            createNotificationTime(hour: 21, minute: 0)   // 9:00 PM
        ]

        for time in notificationTimes {
            scheduleNotification(at: time)
        }
    }
    
    private func scheduleUploadTasks() {
        let now = Date()
        let calendar = Calendar.current
        
        for dayOffset in 0..<7 { // Schedule for the next 7 days
            for time in uploadTimes {
                var nextDateComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: now)
                nextDateComponents.hour = time.hour
                nextDateComponents.minute = time.minute
                nextDateComponents.second = 0
                
                guard let nextDate = calendar.date(from: nextDateComponents) else { continue }
                
                // Move to the specified day in the future
                var futureDateComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: nextDate)
                futureDateComponents.day! += dayOffset
                
                guard let futureDate = calendar.date(from: futureDateComponents) else { continue }
                
                let timeInterval = futureDate.timeIntervalSince(now)
                
                // Schedule the timer
                let timer = Timer.scheduledTimer(timeInterval: timeInterval, target: self, selector: #selector(startUpload), userInfo: nil, repeats: false)
                uploadTimers.append(timer)
            }
        }
    }

    private func createNotificationTime(hour: Int, minute: Int) -> DateComponents {
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        return dateComponents
    }

    private func scheduleNotification(at dateComponents: DateComponents) {
        hapticFeedback()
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
    
    @objc func screenDidLock() {
        print("Screen is locked (off).")
        // Perform actions needed when the screen is locked
        screen = "off"
    }

    @objc func screenDidUnlock() {
        print("Screen is unlocked (on).")
        // Perform actions needed when the screen is unlocked
        screen = "on"
    }
    
    private func isOnPhoneCall() {
        for call in CXCallObserver().calls {
            if call.hasEnded == false {
                on_call = true
                return
            }
        }
        on_call = false
    }
    
    func startScanning() -> Void {
      // Start Scanning
        print("Start scanning...")
        centralManager?.scanForPeripherals(withServices: [CBUUIDs.BLEService_UUIDs[Int(number)!]])
        bleConnection.text = "Scanning..."
        disconnect = false
    }
    
    @objc func configBleConnect() {
        hapticFeedback()
        print("Connect button pressed")
        
        startScanning()
    }
    
    @objc func configPuffRecord() {
        hapticFeedback()
        
        let table_name = "puff_table_" + number
        print("Table name \(table_name)")
        
        let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        
        let fmdb = FMDatabase(url: self.phone_url)

        if !fmdb.open() {
            fatalError("Unable to open database")
        }

        if !fmdb.executeStatements("CREATE TABLE IF NOT EXISTS \(table_name) (id INTEGER PRIMARY KEY AUTOINCREMENT, timestamp INT, timestamp_diff INT)") {
            fatalError("Unable to create table")
        }
        
        print("Database table opened")

        // Begin Transaction
        fmdb.beginTransaction()
        
        let timestamp_diff = timestamp - prev_bluetooth_timestamp
        
        do {
            // SQL statement to insert the data
            let sql = "INSERT INTO \(table_name) (timestamp, timestamp_diff) VALUES (?, ?)"

            let arr = [timestamp, timestamp_diff] as [Any]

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
        
        self.showAlert(title: "Notice", message: "Your puff is recorded.")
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
        hapticFeedback()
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
        print("Disconnect from device")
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
    
    private func hapticFeedback() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
    
    @objc func startUpload() {
        hapticFeedback()
        uploadToStorage(url: phone_url!, retries: 0)
    }
    
    func uploadToStorage(url: URL, retries: Int) {
        // Create a storage reference from our storage service
        let storageRef = storage.reference()

        // Create a reference to the file you want to upload
        let fileRef = storageRef.child("mobile_" + number)

        // Upload the file to the path "/fileRef folder"
        let uploadTask = fileRef.putFile(from: url, metadata: nil) { metadata, error in
            guard let metadata = metadata else {
                // Uh-oh, an error occurred!
                if retries < self.maxRetries {
                    print("Retrying upload (\(retries + 1))...")
                    self.uploadToStorage(url: url, retries: retries + 1)
                    self.showAlert(title: "Upload", message: "Retrying upload (\(retries + 1))...")
                } else {
                    print("Upload failed after \(self.maxRetries) retries")
                    self.showAlert(title: "Upload", message: "Upload failed after \(self.maxRetries) retries.")
                }
                return
            }
          // Metadata contains file metadata such as size, content-type.
          let size = metadata.size
          // You can also access to download URL after upload.
            fileRef.downloadURL { (url, error) in
            guard let downloadURL = url else {
              // Uh-oh, an error occurred!
              return
            }
          }
        }
        
        // Listen for state changes, errors, and completion of the upload.
        uploadTask.observe(.resume) { snapshot in
          // Upload resumed, also fires when the upload starts
            print("Upload resumed, also fires when the upload starts")
            self.showAlert(title: "Upload", message: "Upload resumed.")
        }

        uploadTask.observe(.pause) { snapshot in
          // Upload paused
            print("Upload paused")
            self.showAlert(title: "Upload", message: "Upload paused.")
        }

        uploadTask.observe(.progress) { snapshot in
          // Upload reported progress
          let percentComplete = 100.0 * Double(snapshot.progress!.completedUnitCount)
            / Double(snapshot.progress!.totalUnitCount)
        }

        uploadTask.observe(.success) { snapshot in
          // Upload completed successfully
            print("Upload completed successfully")
            self.showAlert(title: "Upload", message: "Upload completed successfully!")
        }

        uploadTask.observe(.failure) { snapshot in
          if let error = snapshot.error as? NSError {
            switch (StorageErrorCode(rawValue: error.code)!) {
            case .objectNotFound:
              // File doesn't exist
                print("File doesn't exist")
                self.showAlert(title: "Upload", message: "File doesn't exist.")
              break
            case .unauthorized:
              // User doesn't have permission to access file
                print("User doesn't have permission to access file")
                self.showAlert(title: "Upload", message: "User doesn't have permission to access file.")
              break
            case .cancelled:
              // User canceled the upload
                print("User canceled the upload")
                self.showAlert(title: "Upload", message: "User canceled the upload.")
              break

            /* ... */

            case .unknown:
              // Unknown error occurred, inspect the server response
                print("Unknown error occurred, inspect the server response")
                self.showAlert(title: "Upload", message: "Unknown error occurred, inspect the server response.")
              break
            default:
              // A separate error occurred. This is a good place to retry the upload.
                if retries < self.maxRetries {
                    print("Retrying upload (\(retries + 1))...")
                    self.uploadToStorage(url: url, retries: retries + 1)
                    self.showAlert(title: "Upload", message: "Retrying upload (\(retries + 1))...")
                } else {
                    print("Upload failed after \(self.maxRetries) retries")
                    self.showAlert(title: "Upload", message: "Upload failed after \(self.maxRetries) retries.")
                }
              break
            }
          }
        }
    }
    
    @objc func configCalendarEvent() {
        hapticFeedback()
        let events = Utils.calendarInfoEvent()
        let table_name = "calendar_table_" + number

        upload(events: events, table_name: table_name)
    }
    
    func upload(events: [Utils.Events], table_name: String) {
        let group = DispatchGroup()
        var errorOccurred = false

        for event in events {
            group.enter()
            DispatchQueue.global().async(group: group) {
                let fmdb = FMDatabase(url: self.phone_url)

                if !fmdb.open() {
                    print("Unable to open database")
                    errorOccurred = true
                    group.leave()
                    return
                }

                if !fmdb.executeStatements("CREATE TABLE IF NOT EXISTS \(table_name) (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, start_date TEXT, end_date TEXT, location TEXT, latitude DOUBLE, longitude DOUBLE)") {
                    print("Unable to create table")
                    errorOccurred = true
                    fmdb.close()
                    group.leave()
                    return
                }

                fmdb.beginTransaction()
                do {
                    let sql = "INSERT INTO \(table_name) (title, start_date, end_date, location, latitude, longitude) VALUES (?, ?, ?, ?, ?, ?)"
                    let arr: [Any] = [event.title, event.start_date, event.end_date, event.location, event.latitude, event.longitude]

                    try fmdb.executeUpdate(sql, values: arr)
                    fmdb.commit()
                } catch {
                    fmdb.rollback()
                    print("Error: \(error)")
                    errorOccurred = true
                }

                fmdb.close()
                group.leave()
            }
        }

        group.notify(queue: DispatchQueue.main) {
            if events.isEmpty {
                self.showAlert(title: "Notice", message: "There is no calendar event for the next week.")
            } else if !errorOccurred {
                self.showAlert(title: "Notice", message: "Calendar events have been saved successfully.")
            } else {
                self.showAlert(title: "Notice", message: "An error occurred while saving calendar events.")
            }
        }
    }

    func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let action = UIAlertAction(title: "Close", style: .cancel) { _ in
            self.dismiss(animated: true, completion: nil)
        }
        alert.addAction(action)
        self.present(alert, animated: true, completion: nil)
    }
    
    func uploadBluetoothEvents(mag_x: Int, mag_y: Int, mag_z: Int, acc_x: Int, acc_y: Int, acc_z: Int, gyro_x: Int, gyro_y: Int, gyro_z: Int, touch: Int) {

        let table_name = "bluetooth_table_" + number
        print("Table name \(table_name)")
        
        let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        
        let fmdb = FMDatabase(url: self.phone_url)

        if !fmdb.open() {
            fatalError("Unable to open database")
        }

        if !fmdb.executeStatements("CREATE TABLE IF NOT EXISTS \(table_name) (id INTEGER PRIMARY KEY AUTOINCREMENT, mag_x INT, mag_y INT, mag_z INT, acc_x INT, acc_y INT, acc_z INT, gyro_x INT, gyro_y INT, gyro_z INT, touch INT, timestamp INT, timestamp_diff INT)") {
            fatalError("Unable to create table")
        }
        
        print("Database table opened")

        // Begin Transaction
        fmdb.beginTransaction()
        
        let timestamp_diff = timestamp - prev_bluetooth_timestamp
        
        do {
            // SQL statement to insert the data
            let sql = "INSERT INTO \(table_name) (mag_x, mag_y, mag_z, acc_x, acc_y, acc_z, gyro_x, gyro_y, gyro_z, touch, timestamp, timestamp_diff) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"

            let arr = [mag_x, mag_y, mag_z, acc_x, acc_y, acc_z, gyro_x, gyro_y, gyro_z, touch, timestamp, timestamp_diff] as [Any]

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
    
    func uploadEMACount(emaCount: Int) {

        let table_name = "ema_table_" + number
        print("Table name \(table_name)")
        
        let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        
        let fmdb = FMDatabase(url: self.phone_url)

        if !fmdb.open() {
            fatalError("Unable to open database")
        }

        if !fmdb.executeStatements("CREATE TABLE IF NOT EXISTS \(table_name) (id INTEGER PRIMARY KEY AUTOINCREMENT, ema_count INT)") {
            fatalError("Unable to create table")
        }
        
        print("Database table opened")

        // Begin Transaction
        fmdb.beginTransaction()
        
        do {
            // SQL statement to insert the data
            let sql = "INSERT INTO \(table_name) (ema_count) VALUES (?)"

            let arr = [emaCount] as [Any]

            try fmdb.executeUpdate(sql, values: arr)

            // Commit Transaction
            fmdb.commit()
            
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
                HKObjectType.quantityType(forIdentifier: .appleSleepingWristTemperature)!, // appleSleepingWristTemperature
            ])
        } else {
            types = Set([
                HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!, // electrodermalActivity
                HKObjectType.quantityType(forIdentifier: .heartRate)!, // heartRate
            ])
        }
        /// Write permissions to be obtained
        let share: Set = Set([
            HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!,
            HKObjectType.quantityType(forIdentifier: .heartRate)!
        ])

        /// Read permissions to be obtained
        let read: Set = types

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
        // Increment ema_prompted when the user gets the survey notification
        ema_prompted += 1
        print("ema prompted", ema_prompted)
        uploadEMACount(emaCount: ema_prompted)
        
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
            
            print("Peripheral Discovered: \(peripheral)")
            print("Peripheral name: \(peripheral.name ?? "no peripheral name")")
            print ("Advertisement Data : \(advertisementData)")
            
            puffpacketPeripheral = peripheral

            puffpacketPeripheral.delegate = self
            
            centralManager?.connect(puffpacketPeripheral!, options: nil)
            
            print("Puffpacket connected.")
        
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
              

            if characteristic.uuid.isEqual(CBUUIDs.BLE_Characteristic_uuids[Int(number)!])  {

              characteristic1 = characteristic

              peripheral.setNotifyValue(true, for: characteristic1!)
              peripheral.readValue(for: characteristic)

              print("Characteristic 1: \(characteristic1.uuid)")
            }
          }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        
        currentTime = Int64(Date().timeIntervalSince1970 * 1000)
        if (currentTime - lastNotification > 3600000) {
            configPushEvent()
            lastNotification = currentTime
        }
        
        func processSensorData(data: Data) {
            print("Raw Data in Hex: \(data.map { String(format: "%02X", $0) }.joined(separator: " "))")
            
            guard data.count == 20 else {
                print("Invalid data length. Expected 20 bytes.")
                return
            }

            let byteArray = [UInt8](data)
            var bitIndex = 0 // Track current bit position
            
            // Helper function to extract bits
            func extractBits(count: Int) -> Int {
                var value = 0
                for i in 0..<count {
                    let byteIndex = (bitIndex + i) / 8
                    let bitOffset = (bitIndex + i) % 8
                    let bit = Int((byteArray[byteIndex] >> bitOffset) & 1) // Explicit cast
                    value |= (bit << i)
                }
                bitIndex += count
                return value
            }

            // Extract fields\
//            let touch = extractBits(count: 4)
            let gyro_z = extractBits(count: 16)
            let gyro_y = extractBits(count: 16)
            let gyro_x = extractBits(count: 16)
            let acc_z = extractBits(count: 16)
            let acc_y = extractBits(count: 16)
            let acc_x = extractBits(count: 16)
            let mag_z = extractBits(count: 20)
            let mag_y = extractBits(count: 20)
            let mag_x = extractBits(count: 20)
            
            
            mag_x_text.text = "mag_x: " + String(mag_x)
            mag_y_text.text = "mag_y: " + String(mag_y)
            mag_z_text.text = "mag_z: " + String(mag_z)
            acc_x_text.text = "acc_x: " + String(acc_x)
            acc_y_text.text = "acc_y: " + String(acc_y)
            acc_z_text.text = "acc_z: " + String(acc_z)
            gyro_x_text.text = "gyro_x: " + String(gyro_x)
            gyro_y_text.text = "gyro_y: " + String(gyro_y)
            gyro_z_text.text = "gyro_z: " + String(gyro_z)
//            touch_text.text = "touch: " + String(touch)
            
            uploadBluetoothEvents(mag_x: mag_x, mag_y: mag_y, mag_z: mag_z, acc_x: acc_x, acc_y: acc_y, acc_z: acc_z, gyro_x: gyro_x, gyro_y: gyro_y, gyro_z: gyro_z, touch: 1)
        }
        
        processSensorData(data: characteristic.value!)
        
            
//            updatePlot(magNumber: mag_number, currentTime: currentTime)
        
//        let characteristicValue = [UInt8](characteristic.value!)
//
//        var bitString = ""
//        // Convert each byte in the array to binary and append it to the bitString
//        characteristicValue.forEach { byte in
//            var binaryString = String(byte, radix: 2)
//            bitString += binaryString
//        }
//        
//        // for raw mag conversion, little endian
//        // read left to right, rearrange byte. and re-order from end to front
//        let bitString_little = bitString.suffix(8) + bitString.prefix(8)
//        
//        let mag_number = Int(bitString_little, radix: 2)
//        
//        print("Bit string received: \(bitString_little)")
        
//
//        // Check if the bit string is 16 bits long (4 bytes)
//        if bitString.count == 16 {
//            // Get the first 8 bits and last 8 bits
//            let first8Bits = bitString.prefix(8)
//            let last8Bits = bitString.suffix(8)
//
//            // Create a new bit string with the last 8 bits first, followed by the rest, excluding the initial first 8 bits
//            let modifiedBitString = last8Bits + first8Bits
//            print("Modified bit string: \(modifiedBitString)")
//
//            // Detect the last bit as the touch value
//            let touchValue = Int(String(modifiedBitString.last!))!
//
//            // Process the other bits (first 127 bits)
//            var currentBits = modifiedBitString.dropLast()
//
//            // Determine the bit to add based on the first bit
//            let firstBit = currentBits.first!
//            let additionalBit = firstBit == "1" ? "1" : "0"
//
//            // Add the additional bit to make it a 16-bit value
//            currentBits = additionalBit + currentBits
//            
//            // Convert the modified 16-bit value to an Int
//            var currentValue = Int(currentBits, radix: 2)!
//            
//            if (firstBit == "1") {
////                // Invert the bits
////                let invertedBitsString = currentBits.map { $0 == "0" ? "1" : "0" }.joined()
////
////                // Convert the inverted string to an integer
////                var invertedBitsValue = Int(invertedBitsString, radix: 2)!
////
////                // Add 1 to the inverted value to get the two's complement
////                let twosComplementValue = invertedBitsValue + 1
//                
//                currentValue = 0
//            }
//            
//            // Current value in milliwatts. Vin * Vref / 2 ^ (Resolution of ADC)
//            let currentInWatt = Decimal(3.3) * Decimal(currentValue) / pow(Decimal(2), 14)
//
//            print("Touch value: \(touchValue)")
//            print("Current value: \(currentValue)")
//            print("Current value in watt: \(currentInWatt)")
//            
//            uploadBluetoothEvents(decimalCurrentVal: currentInWatt, touchVal: touchValue)
//        } else {
//            print("The bit string is not long enough to perform the operation.")
//        }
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
                print("Error querying heart rate data: \(error!.localizedDescription)")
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
        /// Filtering conditions of the data, using the date as an example (currently 1 second ago as a reference, the actual acquisition of data to be analyzed specifically)
        let start = Calendar.current.date(byAdding: .second, value: -1, to: Date())
        let end = Date() /// Current Date
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictEndDate)

        let query = HKSampleQuery(sampleType: HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, arrs, error in

            guard error == nil else {
                /// Error
                print("Error querying electrodermal activity data: \(error!.localizedDescription)")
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
    
    private func configSleepingWristTemperatureInfo() {
        /// Filtering conditions of the data, using the date as an example (currently 1 second ago as a reference, the actual acquisition of data to be analyzed specifically)
        let start = Calendar.current.date(byAdding: .second, value: -1, to: Date())
        let end = Date() /// Current Date
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictEndDate)

        if #available(iOS 16.0, *) {
            guard let wristTemperatureType = HKObjectType.quantityType(forIdentifier: .appleSleepingWristTemperature) else {
                fatalError("Wrist Temperature Type is not available")
            }
            let query = HKSampleQuery(sampleType: wristTemperatureType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, arrs, error in

                guard error == nil else {
                    /// Error handling
                    print("Error querying wrist temperature data: \(error!.localizedDescription)")
                    return
                }

                if let arrs = arrs {
                    for sample in arrs {
                        if let obj = sample as? HKQuantitySample {
                            /// wrist temperature in degrees Celsius
                            let wristTemperature = obj.quantity.doubleValue(for: HKUnit.degreeCelsius())
                            print("Wrist Temperature: \(wristTemperature) °C, Start Date: \(obj.startDate), End Date: \(obj.endDate)")
                            self.wristTemperature = wristTemperature
                        }
                    }
                } else {
                    print("No wrist temperature data available")
                }
            }

            health_manager.execute(query)
        } else {
            // Fallback on earlier versions
        }
    }

}

extension HomeViewController {
    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - Save Data
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/
    
    @objc private func clearDatabasesDirectory() {
        hapticFeedback()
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
        
        configSleepingWristTemperatureInfo()
        
        isOnPhoneCall()
        
        wifi_connected = isConnectedToWiFi()

        let table_name = "motion_table_" + number

        timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        
        if (prev_timestamp == 0) {
            prev_timestamp = timestamp
        }
        
        let timestamp_diff = timestamp - prev_timestamp

        /// 获取数据库存储路径
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("Unable to access documents directory")
        }
        
        let fmdb = FMDatabase(url: phone_url)

        if !fmdb.open() {
            fatalError("Unable to open database")
        }

        if !fmdb.executeStatements("CREATE TABLE IF NOT EXISTS \(table_name) (id INTEGER PRIMARY KEY AUTOINCREMENT, activity_status INT, rotation_rate_x DOUBLE, rotation_rate_y DOUBLE, rotation_rate_z DOUBLE, magnetic_field_x DOUBLE, magnetic_field_y DOUBLE, magnetic_field_z DOUBLE, acceleration_x DOUBLE, acceleration_y DOUBLE, acceleration_z DOUBLE, counts DOUBLE, distance DOUBLE, floors_ascended DOUBLE, floors_descended DOUBLE, current_pace DOUBLE, current_cadence DOUBLE, average_active_pace DOUBLE, longitude DOUBLE, latitude DOUBLE, heart_rate DOUBLE, electrodermal DOUBLE, sleeping_wrist_temperature DOUBLE, screen TEXT, on_call BOOL, battery_level DOUBLE, battery_state INT, wifi_connected BOOL, timestamp INT, prev_timestamp INT, timestamp_diff INT)") {
            fatalError("Unable to create table")
        }

        // Begin Transaction
        fmdb.beginTransaction()

        do {
            // SQL statement to insert the data
            let sql = "INSERT INTO \(table_name) (activity_status, rotation_rate_x, rotation_rate_y, rotation_rate_z, magnetic_field_x, magnetic_field_y, magnetic_field_z, acceleration_x, acceleration_y, acceleration_z, counts, distance, floors_ascended, floors_descended, current_pace, current_cadence, average_active_pace, longitude, latitude, heart_rate, electrodermal, sleeping_wrist_temperature, screen, on_call, battery_level, battery_state, wifi_connected, timestamp, prev_timestamp, timestamp_diff) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"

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
            arr.append(wristTemperature)
            arr.append(screen as Any)
            arr.append(on_call as Any)
            arr.append(batteryLevel as Any)
            arr.append(batteryState as Any)
            arr.append(wifi_connected as Any)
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
        hapticFeedback()
        
        if switch_btn.isOn == true {
            self.showAlert(title: "Export Data", message: "Switch off sensor data first.")
            return
        }
        // timer?.invalidate()
        // configSave()

        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            fatalError("Unable to access documents directory")
        }

        let url = documents.appendingPathComponent("db.sqlite")
        
        print("url", url)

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

