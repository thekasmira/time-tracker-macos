import SwiftUI
import CoreData

enum NavigationDestination {
    case dashboard
    case companies
    case projects
    case tasks
    case manualEntry
    case payroll
    case export
}

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var timerManager: TimerManager
    @State private var selectedView: NavigationDestination = .dashboard
    
    var body: some View {
        HStack(spacing: 0) {
            SidebarView(selectedView: $selectedView)
                .frame(width: 200)
                .background(Color(hex: "FEF9EF"))
            
            destinationView(for: selectedView)
                .frame(minWidth: 600, minHeight: 400)
                .background(Color(hex: "FEF9EF"))
        }
        .background(Color(hex: "FEF9EF"))
    }
    
    @ViewBuilder
    private func destinationView(for destination: NavigationDestination) -> some View {
        switch destination {
        case .dashboard:
            DashboardView()
        case .companies:
            CompaniesView()
        case .projects:
            ProjectsView()
        case .tasks:
            TasksView()
        case .manualEntry:
            ManualEntryViewWrapper()
        case .payroll:
            PayrollViewWrapper()
        case .export:
            ExportViewWrapper()
        }
    }
}

struct SidebarView: View {
    @Binding var selectedView: NavigationDestination
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button("Dashboard") {
                selectedView = .dashboard
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            
            Button("Companies") {
                selectedView = .companies
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            
            Button("Projects") {
                selectedView = .projects
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            
            Button("Tasks") {
                selectedView = .tasks
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            
            Button("Manual Entry") {
                selectedView = .manualEntry
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            
            Button("Payroll") {
                selectedView = .payroll
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            
            Button("Export") {
                selectedView = .export
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            
            Spacer()
        }
        .padding()
        .background(Color(hex: "FEF9EF"))
    }
}

struct DashboardView: View {
    @EnvironmentObject var timerManager: TimerManager
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingTimerStart = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("TIME TRACKER")
                .font(.custom("Monaco", size: 24))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            if timerManager.isRunning {
                VStack {
                    Text("CURRENTLY TRACKING:")
                        .font(.custom("Monaco", size: 12))
                        .foregroundColor(.secondary)
                    
                    Text(timerManager.currentTaskDescription ?? "Unknown Task")
                        .font(.custom("Monaco", size: 16))
                        .foregroundColor(Color(hex: "FF3A20"))
                    
                    Text(formatTime(timerManager.elapsedTime))
                        .font(.custom("Monaco", size: 28))
                        .fontWeight(.bold)
                        .foregroundColor(Color(hex: "FF3A20"))
                    
                    Button("STOP") {
                        timerManager.stopTimer()
                    }
                    .buttonStyle(RetroButtonStyleConfigurable())
                }
                .padding()
                .background(Color.white.opacity(0.5))
                .overlay(
                    Rectangle()
                        .stroke(.black, lineWidth: 2)
                )
            } else {
                VStack(spacing: 16) {
                    Text("NOT TRACKING")
                        .font(.custom("Monaco", size: 18))
                        .foregroundColor(.secondary)
                    
                    Button("START TIMER") {
                        showingTimerStart = true
                    }
                    .buttonStyle(RetroButtonStyleConfigurable())
                    
                    Text("Or use the menubar to start tracking")
                        .font(.custom("Monaco", size: 10))
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.white.opacity(0.3))
                .overlay(
                    Rectangle()
                        .stroke(.black, lineWidth: 1)
                )
            }
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "FEF9EF"))
        .sheet(isPresented: $showingTimerStart) {
            TimerStartView()
        }
    }
    
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let hours = Int(timeInterval) / 3600
        let minutes = Int(timeInterval) % 3600 / 60
        let seconds = Int(timeInterval) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}

struct CompaniesView: View {
    var body: some View {
        CompanyManagementView()
    }
}

struct ProjectsView: View {
    var body: some View {
        ProjectManagementView()
    }
}

struct TasksView: View {
    var body: some View {
        TaskManagementView()
    }
}

struct ManualEntryViewWrapper: View {
    @State private var showingManualEntry = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("MANUAL TIME ENTRY")
                .font(.custom("Monaco", size: 20))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            VStack(spacing: 16) {
                Text("Add time entries manually for work you forgot to track")
                    .font(.custom("Monaco", size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                Button("ADD MANUAL ENTRY") {
                    showingManualEntry = true
                }
                .buttonStyle(RetroButtonStyleConfigurable())
            }
            .padding()
            .background(Color.white.opacity(0.5))
            .overlay(
                Rectangle()
                    .stroke(.black, lineWidth: 2)
            )
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "FEF9EF"))
        .sheet(isPresented: $showingManualEntry) {
            ManualEntryView()
        }
    }
}

struct PayrollViewWrapper: View {
    var body: some View {
        PayrollView()
    }
}

struct ExportViewWrapper: View {
    var body: some View {
        ExportView()
    }
}

struct RetroButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.custom("Monaco", size: 12))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(hex: "FF3A20"))
            .cornerRadius(0)
            .overlay(
                Rectangle()
                    .stroke(.black, lineWidth: 2)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct TimerStartView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var timerManager: TimerManager
    
    @State private var selectedCompany: Company?
    @State private var selectedProject: Project?
    @State private var selectedTask: Task?
    @State private var notes = ""
    @State private var useUniversalTask = false
    @State private var selectedUniversalTask: Task?
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)])
    private var companies: FetchedResults<Company>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Task.name, ascending: true)],
        predicate: NSPredicate(format: "isUniversal == YES"))
    private var universalTasks: FetchedResults<Task>
    
    var body: some View {
        VStack(spacing: 20) {
            Text("START TIMER")
                .font(.custom("Monaco", size: 18))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 16) {
                Toggle(isOn: $useUniversalTask) {
                    Text("Use Universal Task")
                        .font(.custom("Monaco", size: 12))
                }
                .toggleStyle(RetroToggleStyle())
                
                if useUniversalTask {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("UNIVERSAL TASK:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        Picker("Universal Task", selection: $selectedUniversalTask) {
                            Text("Select Universal Task").tag(Task?.none)
                            ForEach(universalTasks) { task in
                                Text(task.name ?? "Unnamed Task").tag(Task?.some(task))
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .font(.custom("Monaco", size: 12))
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("COMPANY:")
                                .font(.custom("Monaco", size: 12))
                                .fontWeight(.bold)
                            
                            Picker("Company", selection: $selectedCompany) {
                                Text("Select Company").tag(Company?.none)
                                ForEach(companies) { company in
                                    Text(company.name ?? "Unnamed Company").tag(Company?.some(company))
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .font(.custom("Monaco", size: 12))
                        }
                        
                        if let selectedCompany = selectedCompany {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("PROJECT:")
                                    .font(.custom("Monaco", size: 12))
                                    .fontWeight(.bold)
                                
                                Picker("Project", selection: $selectedProject) {
                                    Text("Select Project").tag(Project?.none)
                                    if let projects = selectedCompany.projects?.allObjects as? [Project] {
                                        ForEach(projects.sorted { ($0.name ?? "") < ($1.name ?? "") }, id: \.self) { project in
                                            Text(projectDisplayName(for: project))
                                                .tag(Project?.some(project))
                                        }
                                    }
                                }
                                .pickerStyle(MenuPickerStyle())
                                .font(.custom("Monaco", size: 12))
                            }
                        }
                        
                        if let selectedProject = selectedProject {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("TASK:")
                                    .font(.custom("Monaco", size: 12))
                                    .fontWeight(.bold)
                                
                                Picker("Task", selection: $selectedTask) {
                                    Text("Select Task").tag(Task?.none)
                                    
                                    // Project-specific tasks
                                    if let tasks = selectedProject.tasks?.allObjects as? [Task] {
                                        let projectTasks = tasks.filter { !$0.isUniversal }.sorted { ($0.name ?? "") < ($1.name ?? "") }
                                        ForEach(projectTasks, id: \.self) { task in
                                            Text(taskDisplayName(for: task, isUniversal: false))
                                                .tag(Task?.some(task))
                                        }
                                    }
                                    
                                    // Universal tasks
                                    let allUniversalTasks = Array(universalTasks).sorted { ($0.name ?? "") < ($1.name ?? "") }
                                    ForEach(allUniversalTasks, id: \.self) { task in
                                        Text(taskDisplayName(for: task, isUniversal: true))
                                            .tag(Task?.some(task))
                                    }
                                }
                                .pickerStyle(MenuPickerStyle())
                                .font(.custom("Monaco", size: 12))
                            }
                        }
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("NOTES (OPTIONAL):")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    TextField("Enter notes", text: $notes, axis: .vertical)
                        .font(.custom("Monaco", size: 12))
                        .textFieldStyle(RetroTextFieldStyle())
                        .lineLimit(2...4)
                }
            }
            
            HStack(spacing: 12) {
                Button("CANCEL") {
                    dismiss()
                }
                .buttonStyle(RetroButtonStyleConfigurable(color: .gray))
                
                Button("START") {
                    startTimer()
                }
                .buttonStyle(RetroButtonStyleConfigurable())
                .disabled(!canStartTimer)
            }
        }
        .padding()
        .frame(width: 500, height: 450)
        .background(Color(hex: "FEF9EF"))
        .onChange(of: selectedCompany) { oldValue, newValue in
            selectedProject = nil
            selectedTask = nil
        }
        .onChange(of: selectedProject) { oldValue, newValue in
            selectedTask = nil
        }
    }
    
    private func projectDisplayName(for project: Project) -> String {
        let name = project.name ?? "Unnamed Project"
        if project.billableRate > 0 {
            return "\(name) ($\(String(format: "%.2f", project.billableRate))/hr)"
        } else if let companyRate = selectedCompany?.billableRate, companyRate > 0 {
            return "\(name) ($\(String(format: "%.2f", companyRate))/hr inherited)"
        }
        return name
    }
    
    private func taskDisplayName(for task: Task, isUniversal: Bool) -> String {
        let name = task.name ?? "Unnamed Task"
        let universalSuffix = isUniversal ? " (Universal)" : ""
        if task.billableRate > 0 {
            return "\(name)\(universalSuffix) - $\(String(format: "%.2f", task.billableRate))/hr"
        }
        return "\(name)\(universalSuffix)"
    }
    
    private var canStartTimer: Bool {
        if useUniversalTask {
            return selectedUniversalTask != nil
        } else {
            return selectedCompany != nil && selectedProject != nil && selectedTask != nil
        }
    }
    
    private func startTimer() {
        if useUniversalTask {
            timerManager.startTimer(
                task: selectedUniversalTask,
                project: nil,
                subproject: nil,
                company: nil,
                notes: notes.isEmpty ? nil : notes
            )
        } else {
            timerManager.startTimer(
                task: selectedTask,
                project: selectedProject,
                subproject: nil,
                company: selectedCompany,
                notes: notes.isEmpty ? nil : notes
            )
        }
        dismiss()
    }
}


extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
