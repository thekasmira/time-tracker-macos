import AppKit
import SwiftUI
import CoreData
import Combine

class MenuBarController: ObservableObject {
    private var statusItem: NSStatusItem?
    private var timerManager: TimerManager?
    private let persistenceController = PersistenceController.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        setupMenuBar()
        setupCoreDataNotifications()
    }
    
    func setTimerManager(_ timerManager: TimerManager) {
        self.timerManager = timerManager
        updateMenuBarTitle()
        
        // Observe timer state changes
        timerManager.$isRunning
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.updateMenuBarTitle()
                    self?.updateMenu()
                }
            }
            .store(in: &cancellables)
    }
    
    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.title = "⏱"
            button.font = NSFont.systemFont(ofSize: 14)
            button.toolTip = "Time Tracker"
        }
        
        updateMenu()
    }
    
    private func updateMenuBarTitle() {
        guard let statusItem = statusItem,
              let button = statusItem.button else { return }
        
        if timerManager?.isRunning == true {
            button.title = "⏱ ●"
        } else {
            button.title = "⏱"
        }
    }
    
    private func updateMenu() {
        let menu = NSMenu()
        
        if timerManager?.isRunning == true {
            if let description = timerManager?.currentTaskDescription {
                let currentItem = NSMenuItem(title: "Currently: \(description)", action: nil, keyEquivalent: "")
                currentItem.isEnabled = false
                menu.addItem(currentItem)
                menu.addItem(NSMenuItem.separator())
            }
            
            let stopItem = NSMenuItem(title: "Stop Timer", action: #selector(stopTimer), keyEquivalent: "")
            stopItem.target = self
            menu.addItem(stopItem)
        } else {
            let startItem = NSMenuItem(title: "Start Timer", action: nil, keyEquivalent: "")
            startItem.submenu = createStartMenu()
            menu.addItem(startItem)
        }
        
        menu.addItem(NSMenuItem.separator())
        
        let showAppItem = NSMenuItem(title: "Show Time Tracker", action: #selector(showApp), keyEquivalent: "")
        showAppItem.target = self
        menu.addItem(showAppItem)
        
        let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        
        statusItem?.menu = menu
    }
    
    private func createStartMenu() -> NSMenu {
        let menu = NSMenu()
        let context = persistenceController.container.viewContext
        
        let companiesRequest: NSFetchRequest<Company> = Company.fetchRequest()
        companiesRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Company.name, ascending: true)]
        
        do {
            let companies = try context.fetch(companiesRequest)
            
            if companies.isEmpty {
                let noDataItem = NSMenuItem(title: "No companies found", action: nil, keyEquivalent: "")
                noDataItem.isEnabled = false
                menu.addItem(noDataItem)
                
                let setupItem = NSMenuItem(title: "Open app to set up data", action: #selector(showApp), keyEquivalent: "")
                setupItem.target = self
                menu.addItem(setupItem)
            } else {
                for company in companies {
                    let companyItem = NSMenuItem(title: company.name ?? "Unnamed Company", action: nil, keyEquivalent: "")
                    companyItem.submenu = createProjectMenu(for: company)
                    menu.addItem(companyItem)
                }
            }
        } catch {
            print("Error fetching companies: \(error)")
        }
        
        return menu
    }
    
    private func createProjectMenu(for company: Company) -> NSMenu {
        let menu = NSMenu()
        
        if let projects = company.projects?.allObjects as? [Project], !projects.isEmpty {
            let sortedProjects = projects.sorted { ($0.name ?? "") < ($1.name ?? "") }
            
            for project in sortedProjects {
                let projectItem = NSMenuItem(title: project.name ?? "Unnamed Project", action: nil, keyEquivalent: "")
                projectItem.submenu = createTaskMenu(for: project, company: company)
                menu.addItem(projectItem)
            }
        } else {
            let noProjectsItem = NSMenuItem(title: "No projects", action: nil, keyEquivalent: "")
            noProjectsItem.isEnabled = false
            menu.addItem(noProjectsItem)
        }
        
        return menu
    }
    
    private func createTaskMenu(for project: Project, company: Company) -> NSMenu {
        let menu = NSMenu()
        
        // Add project-specific tasks
        if let tasks = project.tasks?.allObjects as? [Task], !tasks.isEmpty {
            let sortedTasks = tasks.sorted { ($0.name ?? "") < ($1.name ?? "") }
            
            for task in sortedTasks {
                let taskItem = NSMenuItem(title: task.name ?? "Unnamed Task", action: #selector(startTimerWithSelection(_:)), keyEquivalent: "")
                taskItem.target = self
                taskItem.representedObject = TimerSelection(task: task, project: project, subproject: nil, company: company)
                menu.addItem(taskItem)
            }
        } else {
            let noTasksItem = NSMenuItem(title: "No project tasks", action: nil, keyEquivalent: "")
            noTasksItem.isEnabled = false
            menu.addItem(noTasksItem)
        }
        
        // Add universal tasks
        let context = persistenceController.container.viewContext
        let universalTasksRequest: NSFetchRequest<Task> = Task.fetchRequest()
        universalTasksRequest.predicate = NSPredicate(format: "isUniversal == YES")
        universalTasksRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Task.name, ascending: true)]
        
        do {
            let universalTasks = try context.fetch(universalTasksRequest)
            
            if !universalTasks.isEmpty {
                // Add separator if we have both project tasks and universal tasks
                if let tasks = project.tasks?.allObjects as? [Task], !tasks.isEmpty {
                    menu.addItem(NSMenuItem.separator())
                }
                
                // Add universal tasks header
                let universalHeader = NSMenuItem(title: "Universal Tasks:", action: nil, keyEquivalent: "")
                universalHeader.isEnabled = false
                menu.addItem(universalHeader)
                
                for task in universalTasks {
                    let taskItem = NSMenuItem(title: task.name ?? "Unnamed Task", action: #selector(startTimerWithUniversalTaskForProject(_:)), keyEquivalent: "")
                    taskItem.target = self
                    taskItem.representedObject = UniversalTaskSelection(task: task, project: project, company: company)
                    menu.addItem(taskItem)
                }
            }
        } catch {
            print("Error fetching universal tasks: \(error)")
        }
        
        return menu
    }
    
    
    @objc private func startTimerWithSelection(_ sender: NSMenuItem) {
        guard let selection = sender.representedObject as? TimerSelection else { return }
        
        timerManager?.startTimer(
            task: selection.task,
            project: selection.project,
            subproject: selection.subproject,
            company: selection.company
        )
        
        updateMenuBarTitle()
        updateMenu()
    }
    
    @objc private func startTimerWithUniversalTaskForProject(_ sender: NSMenuItem) {
        guard let selection = sender.representedObject as? UniversalTaskSelection else { return }
        
        timerManager?.startTimer(
            task: selection.task,
            project: selection.project,
            subproject: nil,
            company: selection.company
        )
        
        updateMenuBarTitle()
        updateMenu()
    }
    
    
    @objc private func stopTimer() {
        timerManager?.stopTimer()
        updateMenuBarTitle()
        updateMenu()
    }
    
    @objc private func showApp() {
        if let app = NSApplication.shared.delegate as? TimeTrackerApp {
            NSApp.activate(ignoringOtherApps: true)
        }
    }
    
    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
    
    func refreshMenu() {
        updateMenu()
        updateMenuBarTitle()
    }
    
    private func setupCoreDataNotifications() {
        NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave)
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.refreshMenu()
                }
            }
            .store(in: &cancellables)
    }
}

struct TimerSelection {
    let task: Task?
    let project: Project?
    let subproject: Subproject?
    let company: Company?
}

struct UniversalTaskSelection {
    let task: Task
    let project: Project
    let company: Company
}
