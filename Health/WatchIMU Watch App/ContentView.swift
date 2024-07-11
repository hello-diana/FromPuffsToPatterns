//
//  ContentView.swift
//  WatchIMU Watch App
//
//  Created by Yiyang Wang on 4/15/24.
//

import CoreMotion
import SwiftUI
import WatchConnectivity

class WatchSessionManager: NSObject, WCSessionDelegate {
    static let shared = WatchSessionManager()
    
    override private init() {
        super.init() 
    }

    func configWatchConnectivityEvent() {
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    // MARK: - WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        // Handle session activation completion
    }

    func transferDatabaseFile() {
        guard WCSession.default.isReachable else {
            print("WCSession is not reachable")
            return
        }
        
        let databasePath = MotionDataManager.shared.getDatabasePath()
        let fileURL = URL(fileURLWithPath: databasePath)
        
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            print("File does not exist at path: \(fileURL.path)")
            return
        }
        
        do {
            let fileData = try Data(contentsOf: fileURL)
            let tempDirectory = FileManager.default.temporaryDirectory
            let tempFileURL = tempDirectory.appendingPathComponent(fileURL.lastPathComponent)
            
            try fileData.write(to: tempFileURL)
            
            let fileTransfer = WCSession.default.transferFile(tempFileURL, metadata: nil)
            print("File transfer initiated: \(fileTransfer)")
            
        } catch {
            print("Error preparing file for transfer: \(error)")
        }
    }
    
    func clearDatabaseFile() {
        let databasePath = MotionDataManager.shared.getDatabasePath()
        let fileURL = URL(fileURLWithPath: databasePath)
        
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            print("File does not exist at path: \(fileURL.path)")
            return
        }
        
        do {
            try FileManager.default.removeItem(at: fileURL)
            print("File successfully deleted: \(fileURL.path)")
        } catch {
            print("Error deleting file: \(error)")
        }
    }
}

struct ContentView: View {
    private var motionManager = MotionManager()

    private let watchManager = WatchSessionManager.shared
    
    private let motionDataManager = MotionDataManager.shared

    @State private var timer: Timer? = nil
    
    @State private var isToggled: Bool = false
    
    @State private var showAlert = false
    
    var number: String
    
    init(number: String) {
        self.number = number
        MotionDataManager.participantID = number
        print("Motion data manager participant ID", MotionDataManager.participantID)
        motionDataManager.setupDatabase(number: number)
    }

    var body: some View {
        VStack(spacing: 10) {
            Text("Participant ID: \(number)")
            HStack {
                Text("Watch Data: ")

                Toggle("", isOn: $isToggled)
                    .labelsHidden()
                
            }
            .onChange(of: isToggled) {
                if isToggled {
                    configBeginEvent()
                } else {
                    configEndEvent()
                }
            }
            Button(action: {
                watchManager.transferDatabaseFile()
                triggerHapticFeedback()
            }) {
                Text("Send")
            }
            Button(action: {
                showAlert = true
            }) {
                Text("Clear")
            }
            .alert(isPresented: $showAlert) {
                Alert(
                    title: Text("Confirmation"),
                    message: Text("Are you sure you want to clear the cache? This action cannot be undone."),
                    primaryButton: .destructive(Text("Clear")) {
                        watchManager.clearDatabaseFile()
                        triggerHapticFeedback()
                    },
                    secondaryButton: .cancel()
                )
            }
            
        }
        .padding()

        .onAppear {
            watchManager.configWatchConnectivityEvent()
        }

        .onDisappear {
            configEndEvent()
        }
        .navigationBarBackButtonHidden(true)
    }

    /* ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*
     * // MARK: - 点击事件
     * ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄＊ ┄┅┄┅┄┅┄┅┄*/

    private func configBeginEvent() {
        motionManager.startUpdates()

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            configSendToPhoneEvent()
        }
    }

    private func configEndEvent() {
        motionManager.stopUpdates()
        timer?.invalidate()
    }

    private func configSendToPhoneEvent() {
        saveMotionDataToLocalDatabase()
        saveMotionDataToFirebase()

        if WCSession.default.isReachable {
            if let data = motionManager.deviceMotion {
                let send: [String: Double] = [
                    "timestamp": Date().timeIntervalSince1970,
                      "rotation_rate_x": data.rotationRate.x,
                      "rotation_rate_y": data.rotationRate.y,
                      "rotation_rate_z": data.rotationRate.z,
                      "gravity_x": data.gravity.x,
                      "gravity_y": data.gravity.y,
                      "gravity_z": data.gravity.z,
                      "pitch": data.attitude.pitch,
                      "roll": data.attitude.roll,
                      "yaw": data.attitude.yaw,
                      "user_acceleration_x": data.userAcceleration.x,
                      "user_acceleration_y": data.userAcceleration.y,
                      "user_acceleration_z": data.userAcceleration.z,
                      "magnetic_field_x": data.magneticField.field.x,
                      "magnetic_field_y": data.magneticField.field.y,
                      "magnetic_field_z": data.magneticField.field.z]
                WCSession.default.sendMessage(send, replyHandler: nil) { error in
                    print("Error sending message to iPhone: \(error.localizedDescription)")
                }
            }
        } else {
            print("iPhone is not reachable.")
        }
    }
    
    private func saveMotionDataToLocalDatabase() {
        if let data = motionManager.deviceMotion {
            motionDataManager.saveMotionData(data: data)
        }
    }
    
    private func saveMotionDataToFirebase() {
        guard let data = motionManager.deviceMotion else { return }
        
        let motionData: [String: Any] = [
            "timestamp": Date().timeIntervalSince1970,
            "rotation_rate": [
                "x": data.rotationRate.x,
                "y": data.rotationRate.y,
                "z": data.rotationRate.z
            ],
            "gravity": [
                "x": data.gravity.x,
                "y": data.gravity.y,
                "z": data.gravity.z
            ],
            "attitude": [
                "pitch": data.attitude.pitch,
                "roll": data.attitude.roll,
                "yaw": data.attitude.yaw
            ],
            "user_acceleration": [
                "x": data.userAcceleration.x,
                "y": data.userAcceleration.y,
                "z": data.userAcceleration.z
            ],
            "magnetic_field": [
                "x": data.magneticField.field.x,
                "y": data.magneticField.field.y,
                "z": data.magneticField.field.z
            ]
        ]
        
        sendToFirebase(motionData: motionData)
    }

    private func sendToFirebase(motionData: [String: Any]) {
        guard let url = URL(string: "https://puffpatterns-default-rtdb.firebaseio.com/WatchData-" + self.number + ".json") else {
            print("Invalid URL")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            let jsonData = try JSONSerialization.data(withJSONObject: motionData, options: [])
            request.httpBody = jsonData

            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    print("Error sending data to Firebase: \(error.localizedDescription)")
                    return
                }

                if let response = response as? HTTPURLResponse, response.statusCode == 200 {
                    print("Data successfully sent to Firebase")
                } else {
                    print("Error: Unexpected response from Firebase")
                }
            }

            task.resume()
        } catch {
            print("Error serializing JSON: \(error.localizedDescription)")
        }
    }
    
    private func triggerHapticFeedback() {
        WKInterfaceDevice.current().play(.success)
    }
}

#Preview {
    ContentView( number: "")
}
