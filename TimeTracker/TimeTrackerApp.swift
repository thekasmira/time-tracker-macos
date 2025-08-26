import SwiftUI
import UserNotifications

@main
struct TimeTrackerApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var timerManager = TimerManager()
    @StateObject private var menuBarController = MenuBarController()
    
    init() {
        requestNotificationPermissions()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(timerManager)
                .environmentObject(menuBarController)
                .onAppear {
                    menuBarController.setTimerManager(timerManager)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
    
    private func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error)")
            }
        }
    }
}
