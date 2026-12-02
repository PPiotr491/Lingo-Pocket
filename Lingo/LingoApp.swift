//
//  LingoApp.swift
//  Lingo
//
//  Created by stud on 04/11/2026.
//

import SwiftUI

@main
struct LingoApp: App {
    @StateObject private var progressManager = ProgressManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(progressManager)
        }
    }
}
