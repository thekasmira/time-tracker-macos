import SwiftUI
import CoreData

struct ManualEntryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedDate = Date()
    @State private var startTime = Date()
    @State private var endTime = Date()
    @State private var selectedCompany: Company?
    @State private var selectedProject: Project?
    @State private var selectedTask: Task?
    @State private var notes = ""
    @State private var useUniversalTask = false
    @State private var selectedUniversalTask: Task?
    @State private var showingResult = false
    @State private var resultMessage = ""
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)])
    private var companies: FetchedResults<Company>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Task.name, ascending: true)],
        predicate: NSPredicate(format: "isUniversal == YES"))
    private var universalTasks: FetchedResults<Task>
    
    var body: some View {
        VStack(spacing: 20) {
            Text("MANUAL TIME ENTRY")
                .font(.custom("Monaco", size: 20))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Date Selection
                    VStack(alignment: .leading, spacing: 4) {
                        Text("DATE:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        DatePicker("Date", selection: $selectedDate, displayedComponents: .date)
                            .datePickerStyle(CompactDatePickerStyle())
                            .font(.custom("Monaco", size: 12))
                    }
                    
                    // Time Selection
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("START TIME:")
                                .font(.custom("Monaco", size: 12))
                                .fontWeight(.bold)
                            
                            DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
                                .datePickerStyle(CompactDatePickerStyle())
                                .font(.custom("Monaco", size: 12))
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("END TIME:")
                                .font(.custom("Monaco", size: 12))
                                .fontWeight(.bold)
                            
                            DatePicker("End Time", selection: $endTime, displayedComponents: .hourAndMinute)
                                .datePickerStyle(CompactDatePickerStyle())
                                .font(.custom("Monaco", size: 12))
                        }
                    }
                    
                    // Duration Display
                    VStack(alignment: .leading, spacing: 4) {
                        Text("DURATION:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        Text(durationText)
                            .font(.custom("Monaco", size: 14))
                            .foregroundColor(Color(hex: "FF3A20"))
                            .fontWeight(.bold)
                    }
                    
                    // Task Selection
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
                    
                    // Notes
                    VStack(alignment: .leading, spacing: 4) {
                        Text("NOTES (OPTIONAL):")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        TextField("Enter notes", text: $notes, axis: .vertical)
                            .font(.custom("Monaco", size: 12))
                            .textFieldStyle(RetroTextFieldStyle())
                            .lineLimit(3...6)
                    }
                }
                .padding()
            }
            
            HStack(spacing: 12) {
                Button("CANCEL") {
                    dismiss()
                }
                .buttonStyle(RetroButtonStyleConfigurable(color: .gray))
                
                Button("SAVE ENTRY") {
                    saveManualEntry()
                }
                .buttonStyle(RetroButtonStyleConfigurable())
                .disabled(!canSave)
            }
        }
        .padding()
        .frame(width: 600, height: 700)
        .background(Color(hex: "FEF9EF"))
        .onChange(of: selectedCompany) { oldValue, newValue in
            selectedProject = nil
            selectedTask = nil
        }
        .onChange(of: selectedProject) { oldValue, newValue in
            selectedTask = nil
        }
        .alert("Manual Entry Result", isPresented: $showingResult) {
            Button("OK", role: .cancel) {
                if resultMessage.contains("successful") {
                    dismiss()
                }
            }
        } message: {
            Text(resultMessage)
        }
        .onAppear {
            setupDefaultTimes()
        }
    }
    
    private var durationText: String {
        let combinedStartTime = Calendar.current.dateBySettingTimeOfDay(
            hour: Calendar.current.component(.hour, from: startTime),
            minute: Calendar.current.component(.minute, from: startTime),
            second: 0,
            on: selectedDate
        ) ?? startTime
        
        let combinedEndTime = Calendar.current.dateBySettingTimeOfDay(
            hour: Calendar.current.component(.hour, from: endTime),
            minute: Calendar.current.component(.minute, from: endTime),
            second: 0,
            on: selectedDate
        ) ?? endTime
        
        let duration = combinedEndTime.timeIntervalSince(combinedStartTime)
        
        if duration <= 0 {
            return "Invalid duration"
        }
        
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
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
    
    private var canSave: Bool {
        let combinedStartTime = Calendar.current.dateBySettingTimeOfDay(
            hour: Calendar.current.component(.hour, from: startTime),
            minute: Calendar.current.component(.minute, from: startTime),
            second: 0,
            on: selectedDate
        ) ?? startTime
        
        let combinedEndTime = Calendar.current.dateBySettingTimeOfDay(
            hour: Calendar.current.component(.hour, from: endTime),
            minute: Calendar.current.component(.minute, from: endTime),
            second: 0,
            on: selectedDate
        ) ?? endTime
        
        let validTime = combinedEndTime > combinedStartTime
        
        if useUniversalTask {
            return validTime && selectedUniversalTask != nil
        } else {
            return validTime && selectedCompany != nil && selectedProject != nil && selectedTask != nil
        }
    }
    
    private func setupDefaultTimes() {
        let now = Date()
        let calendar = Calendar.current
        
        // Set start time to 1 hour ago
        startTime = calendar.date(byAdding: .hour, value: -1, to: now) ?? now
        endTime = now
    }
    
    private func saveManualEntry() {
        let context = viewContext
        let timeEntry = TimeEntry(context: context)
        
        // Combine date with times
        let combinedStartTime = Calendar.current.dateBySettingTimeOfDay(
            hour: Calendar.current.component(.hour, from: startTime),
            minute: Calendar.current.component(.minute, from: startTime),
            second: 0,
            on: selectedDate
        ) ?? startTime
        
        let combinedEndTime = Calendar.current.dateBySettingTimeOfDay(
            hour: Calendar.current.component(.hour, from: endTime),
            minute: Calendar.current.component(.minute, from: endTime),
            second: 0,
            on: selectedDate
        ) ?? endTime
        
        timeEntry.uuid = UUID()
        timeEntry.startTime = combinedStartTime
        timeEntry.endTime = combinedEndTime
        timeEntry.createdAt = Date()
        timeEntry.notes = notes.isEmpty ? nil : notes
        
        if useUniversalTask {
            timeEntry.task = selectedUniversalTask
            timeEntry.project = nil
            timeEntry.company = nil
        } else {
            timeEntry.task = selectedTask
            timeEntry.project = selectedProject
            timeEntry.company = selectedCompany
        }
        
        timeEntry.calculatedRate = timeEntry.calculateRate()
        
        do {
            try context.save()
            let duration = combinedEndTime.timeIntervalSince(combinedStartTime)
            let hours = duration / 3600
            resultMessage = "Manual entry saved successfully!\nDuration: \(String(format: "%.2f", hours)) hours"
            showingResult = true
        } catch {
            resultMessage = "Error saving manual entry: \(error.localizedDescription)"
            showingResult = true
        }
    }
}

extension Calendar {
    func dateBySettingTimeOfDay(hour: Int, minute: Int, second: Int, on date: Date) -> Date? {
        var components = dateComponents([.year, .month, .day], from: date)
        components.hour = hour
        components.minute = minute
        components.second = second
        return self.date(from: components)
    }
}