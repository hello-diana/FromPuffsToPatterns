//
//  Utils.swift
//  Health
//
//  Created by Shilin Wang on 2024/2/13.
//

import EventKit
import HealthKit
import UIKit

class Utils: NSObject {
    /// demo 以步数为示例，后续有需要更多的权限可以在此添加
    static let types = Set([
        HKObjectType.quantityType(forIdentifier: .stepCount)!, // 步数
        HKObjectType.quantityType(forIdentifier: .electrodermalActivity)!, // 皮电活动
        HKObjectType.quantityType(forIdentifier: .heartRate)!, // 心率

    ])

    struct Events: Equatable {
        var title: String
        
        var start_date: String
        
        var end_date: String
        
        var location: String
        
        var latitude: String
        
        var longitude: String
    }

    static func calendarInfoEvent() -> [Events] {
        /// remove duplicate method
        func removeDuplicatesEvent<T: Equatable>(from array: [T]) -> [T] {
            var unique_arr = [T]()

            for element in array {
                if !unique_arr.contains(element) {
                    unique_arr.append(element)
                }
            }

            return unique_arr
        }

        let event_store = EKEventStore()

        var event_arr: [Events] = []

        let group = DispatchGroup()

        group.enter()
        
        _ = EKEventStore.authorizationStatus(for: .event)
        
        if #available(iOS 17.0, *) {
            event_store.requestFullAccessToEvents{ granted, error in
                guard granted == true else {
                    // No access to calendar
                    print("iOS: 17, No access to calendar")
                    return
                }
                
                // Get current calendar
                let calendar = Calendar.current

                // Get current date
                let current_date = Date()

                // Create Calendar Components
                var components = calendar.dateComponents([.year, .month, .day], from: current_date)

                // Set the time of the date component to 0:00:00
                components.hour = 0
                components.minute = 0
                components.second = 0

                // Creating a date from a calendar.date component
                guard let start_date = calendar.date(from: components) else {
                    print("Failed to create start date.")
                    return
                }
                
                let sevenDaysInSeconds = 7 * 24 * 60 * 60 // Number of seconds in seven days
                let end_date = current_date.addingTimeInterval(TimeInterval(sevenDaysInSeconds))

                // Set the end date of the component to seven days later
                components = calendar.dateComponents([.year, .month, .day], from: end_date)
                components.hour = 23
                components.minute = 59
                components.second = 59

                // Creating a date from a calendar.date component
                guard let end_date = calendar.date(from: components) else {
                    print("Failed to create end date.")
                    return
                }

                // Create an event search predicate
                let predicate = event_store.predicateForEvents(withStart: start_date, end: end_date, calendars: nil)

                // Get events matching predicates
                let events = event_store.events(matching: predicate)

                // Print the title and start time of each event
                for event in events {
                    let format = DateFormatter()
                    format.dateFormat = "yyyy-MM-dd HH:mm:ss"
                    
                    let info = Events(title: event.title, start_date: format.string(from: event.startDate), end_date: format.string(from: event.endDate), location: event.structuredLocation?.title ?? "", latitude: String(event.structuredLocation?.geoLocation?.coordinate.latitude ?? 0.0), longitude: String(event.structuredLocation?.geoLocation?.coordinate.longitude ?? 0.0))
                    event_arr.append(info)
                }
                group.leave()
            }
        } else {
            event_store.requestAccess(to: .event) { granted, _ in
                guard granted == true else {
                    // No access to calendar
                    print("No access to calendar")
                    return
                }
                
                // Get current calendar
                let calendar = Calendar.current
                
                // Get current date
                let current_date = Date()
                
                // Create Calendar Components
                var components = calendar.dateComponents([.year, .month, .day], from: current_date)
                
                // Set the time of the date component to 0:00:00
                components.hour = 0
                components.minute = 0
                components.second = 0
                
                // Creating a date from a calendar.date component
                guard let start_date = calendar.date(from: components) else {
                    print("Failed to create start date.")
                    return
                }
                
                // Set the time of the date component to 23:59:59
                components.hour = 23
                components.minute = 59
                components.second = 59
                
                // Creating a date from a calendar.date component
                guard let end_date = calendar.date(from: components) else {
                    print("Failed to create end date.")
                    return
                }
                
                // Create an event search predicate
                let predicate = event_store.predicateForEvents(withStart: start_date, end: end_date, calendars: nil)
                
                // Get events matching predicates
                let events = event_store.events(matching: predicate)
                
                // Print the title and start time of each event
                for event in events {
                    let format = DateFormatter()
                    format.dateFormat = "yyyy-MM-dd HH:mm:ss"
                    
                    
                    let info = Events(title: event.title, start_date: format.string(from: event.startDate), end_date: format.string(from: event.endDate), location: event.structuredLocation?.title ?? "", latitude: String(event.structuredLocation?.geoLocation?.coordinate.latitude ?? 0.0), longitude: String(event.structuredLocation?.geoLocation?.coordinate.longitude ?? 0.0))
                    
                    event_arr.append(info)
                }
                group.leave()
            }
        }

        group.wait()

        return removeDuplicatesEvent(from: event_arr)
    }
}
