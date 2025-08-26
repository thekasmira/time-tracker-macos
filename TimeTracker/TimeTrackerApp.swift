//
//  TimeTrackerApp.swift
//  TimeTracker
//
//  Created by Kasmira Stockton on 8/26/25.
//

import SwiftUI

@main
struct TimeTrackerApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
