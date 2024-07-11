//
//  AccelerometerDataCollector.swift
//  Health
//
//  Created by Yiyang Wang on 11/14/23.
//

import Foundation
import CoreMotion

class SensorDataManager {
    let sensorRecorder = CMSensorRecorder()

    func startAccelerometerRecording() {
        DispatchQueue.global(qos: .background).async {
            guard CMSensorRecorder.isAccelerometerRecordingAvailable() else {
                DispatchQueue.main.async {
                    print("Accelerometer recording is not available.")
                }
                return
            }

//             Start recording for 7 days
            self.sensorRecorder.recordAccelerometer(forDuration: 60 * 60 * 24 * 7) // 7 days
        }
    }


    func retrieveAccelerometerData() {
        let now = Date()
//        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: now)!
        let sevenDaysAgo = Calendar.current.date(byAdding: .minute, value: -1 , to: now)!

        // Retrieve data
        if let dataList = sensorRecorder.accelerometerData(from: sevenDaysAgo, to: now) {
            for data in dataList {
                if let accelerometerData = data as? CMRecordedAccelerometerData {
                    let acceleration = accelerometerData.acceleration
                    print("Timestamp: \(accelerometerData.startDate), x: \(acceleration.x), y: \(acceleration.y), z: \(acceleration.z)")
                }
            }
        } else {
            print("No accelerometer data available.")
        }
    }

}

extension CMSensorDataList: Sequence {
    public typealias Iterator = NSFastEnumerationIterator
    public func makeIterator() -> NSFastEnumerationIterator {
        return NSFastEnumerationIterator(self)
    }
}
