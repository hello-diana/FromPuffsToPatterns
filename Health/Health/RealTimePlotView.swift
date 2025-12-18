//
//  DataVisualizationViewController.swift
//  Health
//
//  Created by Yiyang Wang on 11/6/24.
//

import Charts
import SwiftUI

enum Constants {
    static let updateInterval = 0.05
}

struct MagnetometerData: Identifiable, Comparable {
    static func < (lhs: MagnetometerData, rhs: MagnetometerData) -> Bool {
        return lhs.time < rhs.time
    }
    
    let id = UUID()
    let time: Int64
    let magnetomer: Int
}

struct RealTimePlotView: View {
    let maxDataPoints = 100 // Max number of points displayed
    @State private var overallData: [MagnetometerData] = []
    @State private var dataMin: MagnetometerData = .init(time: 0, magnetomer: 0)
    @State private var dataMax: MagnetometerData = .init(time: 0, magnetomer: 0)

    var body: some View {
        Chart(overallData) {
              LineMark(
                x: .value("Time", $0.time),
                y: .value("Magenetomer readings", $0.magnetomer)
              )
              .symbol(.circle)
              .interpolationMethod(.catmullRom)
              
              AreaMark(
                x: .value("Time", $0.time),
                y: .value("Magenetomer readings", $0.magnetomer)
              )
              .interpolationMethod(.catmullRom)
              .foregroundStyle(Color.accentColor.opacity(0.2))
        }
        .onReceive(DataProvider.shared.$newData) { newData in
            if let newData = newData {
                updateData(newData: newData)
            }
        }
        .chartXAxis {
          AxisMarks(values: .stride(by: .second, count: 1)) { _ in
            AxisValueLabel(format: .dateTime.month(.abbreviated).year(.twoDigits), centered: true)
          }
        }
        .chartYScale(domain: 55000 ... 58000)
        .chartXScale(domain: dataMin.time ... dataMax.time)
        .frame(height: 300)
        .padding()
        .clipped()
    }
    
    func updateData(newData: MagnetometerData) {
        // Limit data count
        if overallData.count >= maxDataPoints {
            overallData.removeFirst(overallData.count - maxDataPoints)
        }
        
        // Append new data
        overallData.append(newData)
        
        // Update min and max for scaling
        dataMin = overallData.min() ?? .init(time: 0, magnetomer: 0)
        dataMax = overallData.max() ?? .init(time: 0, magnetomer: 0)
        
        print("Updated data count: \(overallData.count)")
        print("Data: \(overallData)")
    }
}

class DataProvider: ObservableObject {
    static let shared = DataProvider()
    @Published var newData: MagnetometerData? = nil
}
