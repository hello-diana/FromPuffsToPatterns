//
//  NumberInputInterfaceController.swift
//  WatchIMU Watch App
//
//  Created by Yiyang Wang on 5/28/24.
//

import SwiftUI

struct NumberInputView: View {
    // TODO: Change textfield to a default participant ID
    @State private var number: String = "528"
    @State private var isNavigated: Bool = false

    var body: some View {
        NavigationStack {
            VStack {
                TextField("Enter number", text: $number)
                    .padding()

                Button(action: {
                    isNavigated = true
                }) {
                    Text("Next")
                }
                .padding()
            }
            .padding()
            .navigationDestination(isPresented: $isNavigated) {
                ContentView(number: number)
            }
        }
    }
}

