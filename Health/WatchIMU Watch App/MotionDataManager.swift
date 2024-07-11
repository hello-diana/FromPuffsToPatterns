//
//  MotionDataManager.swift
//  WatchIMU Watch App
//
//  Created by Yiyang Wang on 5/24/24.
//

import Foundation
import SQLite
import CoreMotion

class MotionDataManager {
    static let shared = MotionDataManager()
    static var participantID = ""

    private var db: Connection?
    private let motionData = Table("motionData")
    
    private let id = Expression<Int64>("id")
    private let timestamp = Expression<Double>("timestamp")
    private let rotationRateX = Expression<Double>("rotationRateX")
    private let rotationRateY = Expression<Double>("rotationRateY")
    private let rotationRateZ = Expression<Double>("rotationRateZ")
    private let gravityX = Expression<Double>("gravityX")
    private let gravityY = Expression<Double>("gravityY")
    private let gravityZ = Expression<Double>("gravityZ")
    private let pitch = Expression<Double>("pitch")
    private let roll = Expression<Double>("roll")
    private let yaw = Expression<Double>("yaw")
    private let userAccelerationX = Expression<Double>("userAccelerationX")
    private let userAccelerationY = Expression<Double>("userAccelerationY")
    private let userAccelerationZ = Expression<Double>("userAccelerationZ")
    private let magneticFieldX = Expression<Double>("magneticFieldX")
    private let magneticFieldY = Expression<Double>("magneticFieldY")
    private let magneticFieldZ = Expression<Double>("magneticFieldZ")

    private init() {
        //
    }

    func setupDatabase(number: String) {
        do {
            let documentDirectory = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            let fileUrl = documentDirectory.appendingPathComponent("WatchData" + number).appendingPathExtension("sqlite3")
            
            if FileManager.default.fileExists(atPath: fileUrl.path) {
                // Database already exists, open the connection
                db = try Connection(fileUrl.path)
                print("Database already exists at path: \(fileUrl.path)")
            } else {
                // Database does not exist, create it and set up tables
                db = try Connection(fileUrl.path)
                createTable()
                print("Database created at path: \(fileUrl.path)")
            }
        } catch {
            print("Error setting up database: \(error)")
        }
    }

    private func createTable() {
        let createTable = motionData.create { table in
            table.column(id, primaryKey: .autoincrement)
            table.column(timestamp)
            table.column(rotationRateX)
            table.column(rotationRateY)
            table.column(rotationRateZ)
            table.column(gravityX)
            table.column(gravityY)
            table.column(gravityZ)
            table.column(pitch)
            table.column(roll)
            table.column(yaw)
            table.column(userAccelerationX)
            table.column(userAccelerationY)
            table.column(userAccelerationZ)
            table.column(magneticFieldX)
            table.column(magneticFieldY)
            table.column(magneticFieldZ)
        }

        do {
            try db?.run(createTable)
        } catch {
            print("Error creating table: \(error)")
        }
    }

    func saveMotionData(data: CMDeviceMotion) {
        let insertData = motionData.insert(
            timestamp <- Date().timeIntervalSince1970,
            rotationRateX <- data.rotationRate.x,
            rotationRateY <- data.rotationRate.y,
            rotationRateZ <- data.rotationRate.z,
            gravityX <- data.gravity.x,
            gravityY <- data.gravity.y,
            gravityZ <- data.gravity.z,
            pitch <- data.attitude.pitch,
            roll <- data.attitude.roll,
            yaw <- data.attitude.yaw,
            userAccelerationX <- data.userAcceleration.x,
            userAccelerationY <- data.userAcceleration.y,
            userAccelerationZ <- data.userAcceleration.z,
            magneticFieldX <- data.magneticField.field.x,
            magneticFieldY <- data.magneticField.field.y,
            magneticFieldZ <- data.magneticField.field.z
        )

        do {
            try db?.run(insertData)
            print("Motion data saved.")
        } catch {
            print("Error inserting data: \(error)")
        }
    }

    func getDatabasePath() -> String {
        do {
            let documentDirectory = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            let fileUrl = documentDirectory.appendingPathComponent("WatchData" + MotionDataManager.participantID).appendingPathExtension("sqlite3")
            return fileUrl.path
        } catch {
            print("Error getting database path: \(error)")
            return ""
        }
    }
}
