import Foundation
import CoreData
import UserNotifications
import Combine

class TimerManager: ObservableObject {
    @Published var isRunning = false
    @Published var elapsedTime: TimeInterval = 0
    @Published var currentTaskDescription: String?
    
    private var timer: Timer?
    private var checkInTimer: Timer?
    private var startTime: Date?
    private var currentTimeEntry: TimeEntry?
    private var checkInMissedCount = 0
    private let persistenceController = PersistenceController.shared
    
    private var currentTask: Task?
    private var currentProject: Project?
    private var currentSubproject: Subproject?
    private var currentCompany: Company?
    
    init() {
        loadActiveTimeEntry()
        setupNotifications()
    }
    
    private func setupNotifications() {
        UNUserNotificationCenter.current().delegate = NotificationHandler.shared
        NotificationHandler.shared.timerManager = self
    }
    
    func startTimer(
        task: Task?,
        project: Project?,
        subproject: Subproject? = nil,
        company: Company?,
        notes: String? = nil
    ) {
        guard !isRunning else { return }
        
        let context = persistenceController.container.viewContext
        let timeEntry = TimeEntry(context: context)
        timeEntry.uuid = UUID()
        timeEntry.startTime = Date()
        timeEntry.createdAt = Date()
        timeEntry.notes = notes
        timeEntry.task = task
        timeEntry.project = project
        timeEntry.subproject = subproject
        timeEntry.company = company
        timeEntry.calculatedRate = timeEntry.calculateRate()
        
        currentTimeEntry = timeEntry
        currentTask = task
        currentProject = project
        currentSubproject = subproject
        currentCompany = company
        
        startTime = Date()
        isRunning = true
        elapsedTime = 0
        
        updateTaskDescription()
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.updateElapsedTime()
        }
        
        scheduleCheckIn()
        saveTimeEntry()
    }
    
    func stopTimer() {
        guard isRunning else { return }
        
        timer?.invalidate()
        timer = nil
        checkInTimer?.invalidate()
        checkInTimer = nil
        
        if let timeEntry = currentTimeEntry {
            timeEntry.endTime = Date()
            timeEntry.calculatedRate = timeEntry.calculateRate()
        }
        
        isRunning = false
        elapsedTime = 0
        currentTaskDescription = nil
        currentTimeEntry = nil
        checkInMissedCount = 0
        
        saveTimeEntry()
        clearActiveTimeEntry()
    }
    
    private func updateElapsedTime() {
        guard let startTime = startTime else { return }
        elapsedTime = Date().timeIntervalSince(startTime)
    }
    
    private func updateTaskDescription() {
        var description = ""
        
        if let company = currentCompany {
            description += company.name ?? "Unknown Company"
        }
        
        if let project = currentProject {
            if !description.isEmpty { description += " → " }
            description += project.name ?? "Unknown Project"
        }
        
        if let subproject = currentSubproject {
            description += " → \(subproject.name ?? "Unknown Subproject")"
        }
        
        if let task = currentTask {
            if !description.isEmpty { description += " → " }
            description += task.name ?? "Unknown Task"
        }
        
        currentTaskDescription = description.isEmpty ? "Untitled Task" : description
    }
    
    private func scheduleCheckIn() {
        checkInTimer = Timer.scheduledTimer(withTimeInterval: 30 * 60, repeats: true) { _ in
            self.sendCheckInNotification()
        }
    }
    
    private func sendCheckInNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Time Tracker Check-in"
        content.body = "Are you still working on: \(currentTaskDescription ?? "current task")?"
        content.sound = .default
        content.categoryIdentifier = "TIME_CHECKIN"
        
        let request = UNNotificationRequest(
            identifier: "checkin-\(UUID().uuidString)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        
        UNUserNotificationCenter.current().add(request)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 5 * 60) {
            self.handleMissedCheckIn()
        }
    }
    
    func handleCheckInResponse(_ response: CheckInResponse) {
        checkInMissedCount = 0
        
        switch response {
        case .continueWorking:
            break
        case .stop:
            stopTimer()
        case .switchTask:
            break
        }
    }
    
    private func handleMissedCheckIn() {
        checkInMissedCount += 1
        if checkInMissedCount >= 1 {
            stopTimer()
        }
    }
    
    private func saveTimeEntry() {
        persistenceController.save()
        saveActiveTimeEntryToUserDefaults()
    }
    
    private func saveActiveTimeEntryToUserDefaults() {
        if let timeEntry = currentTimeEntry,
           let uuid = timeEntry.uuid {
            UserDefaults.standard.set(uuid.uuidString, forKey: "activeTimeEntryUUID")
        } else {
            UserDefaults.standard.removeObject(forKey: "activeTimeEntryUUID")
        }
    }
    
    private func loadActiveTimeEntry() {
        guard let uuidString = UserDefaults.standard.string(forKey: "activeTimeEntryUUID"),
              let uuid = UUID(uuidString: uuidString) else { return }
        
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(format: "uuid == %@ AND endTime == nil", uuid as CVarArg)
        
        do {
            let results = try context.fetch(request)
            if let timeEntry = results.first {
                currentTimeEntry = timeEntry
                currentTask = timeEntry.task
                currentProject = timeEntry.project
                currentSubproject = timeEntry.subproject
                currentCompany = timeEntry.company
                
                if let startTime = timeEntry.startTime {
                    self.startTime = startTime
                    isRunning = true
                    updateTaskDescription()
                    
                    timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                        self.updateElapsedTime()
                    }
                    
                    scheduleCheckIn()
                }
            }
        } catch {
            print("Failed to load active time entry: \(error)")
        }
    }
    
    private func clearActiveTimeEntry() {
        UserDefaults.standard.removeObject(forKey: "activeTimeEntryUUID")
    }
}

enum CheckInResponse {
    case continueWorking
    case stop
    case switchTask
}

class NotificationHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationHandler()
    weak var timerManager: TimerManager?
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        switch response.actionIdentifier {
        case "CONTINUE_ACTION":
            timerManager?.handleCheckInResponse(.continueWorking)
        case "STOP_ACTION":
            timerManager?.handleCheckInResponse(.stop)
        case "SWITCH_ACTION":
            timerManager?.handleCheckInResponse(.switchTask)
        case UNNotificationDefaultActionIdentifier:
            timerManager?.handleCheckInResponse(.continueWorking)
        default:
            break
        }
        
        completionHandler()
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
