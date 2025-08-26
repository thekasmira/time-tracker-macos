import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct ExportView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var startDate = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @State private var endDate = Date()
    @State private var selectedCompany: Company?
    @State private var selectedProject: Project?
    @State private var selectedTask: Task?
    @State private var includeNotes = true
    @State private var showingExportResult = false
    @State private var exportMessage = ""
    @State private var isExporting = false
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)])
    private var companies: FetchedResults<Company>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.name, ascending: true)])
    private var projects: FetchedResults<Project>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Task.name, ascending: true)])
    private var tasks: FetchedResults<Task>
    
    var body: some View {
        VStack(spacing: 20) {
            Text("EXPORT TO CSV")
                .font(.custom("Monaco", size: 20))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("DATE RANGE:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        HStack {
                            VStack(alignment: .leading) {
                                Text("FROM:")
                                    .font(.custom("Monaco", size: 10))
                                DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                                    .datePickerStyle(CompactDatePickerStyle())
                                    .font(.custom("Monaco", size: 10))
                            }
                            
                            VStack(alignment: .leading) {
                                Text("TO:")
                                    .font(.custom("Monaco", size: 10))
                                DatePicker("End Date", selection: $endDate, displayedComponents: .date)
                                    .datePickerStyle(CompactDatePickerStyle())
                                    .font(.custom("Monaco", size: 10))
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("FILTERS:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Company:")
                                .font(.custom("Monaco", size: 10))
                            
                            Picker("Company", selection: $selectedCompany) {
                                Text("All Companies").tag(Company?.none)
                                ForEach(companies) { company in
                                    Text(company.name ?? "Unnamed Company").tag(Company?.some(company))
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .font(.custom("Monaco", size: 10))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Project:")
                                .font(.custom("Monaco", size: 10))
                            
                            Picker("Project", selection: $selectedProject) {
                                Text("All Projects").tag(Project?.none)
                                ForEach(filteredProjects) { project in
                                    Text(project.name ?? "Unnamed Project").tag(Project?.some(project))
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .font(.custom("Monaco", size: 10))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Task:")
                                .font(.custom("Monaco", size: 10))
                            
                            Picker("Task", selection: $selectedTask) {
                                Text("All Tasks").tag(Task?.none)
                                ForEach(filteredTasks) { task in
                                    Text(task.name ?? "Unnamed Task").tag(Task?.some(task))
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .font(.custom("Monaco", size: 10))
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("OPTIONS:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        Toggle(isOn: $includeNotes) {
                            Text("Include Notes")
                                .font(.custom("Monaco", size: 12))
                        }
                        .toggleStyle(RetroToggleStyle())
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PREVIEW:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        Text("Entries found: \(previewCount)")
                            .font(.custom("Monaco", size: 10))
                            .foregroundColor(.secondary)
                        
                        if previewCount > 0 {
                            let (hours, earnings) = previewTotals
                            Text("Total hours: \(hours, specifier: "%.2f")")
                                .font(.custom("Monaco", size: 10))
                                .foregroundColor(.secondary)
                            Text("Total earnings: $\(earnings, specifier: "%.2f")")
                                .font(.custom("Monaco", size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
            }
            
            Spacer()
            
            Button("EXPORT CSV") {
                exportToCSV()
            }
            .buttonStyle(RetroButtonStyleConfigurable())
            .disabled(isExporting || previewCount == 0)
            
            if isExporting {
                Text("Exporting...")
                    .font(.custom("Monaco", size: 12))
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "FEF9EF"))
        .alert("Export Result", isPresented: $showingExportResult) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(exportMessage)
        }
        .onChange(of: selectedCompany) { oldValue, newValue in
            selectedProject = nil
            selectedTask = nil
        }
        .onChange(of: selectedProject) { oldValue, newValue in
            selectedTask = nil
        }
    }
    
    private var filteredProjects: [Project] {
        if let selectedCompany = selectedCompany {
            return selectedCompany.projects?.allObjects as? [Project] ?? []
        }
        return Array(projects)
    }
    
    private var filteredTasks: [Task] {
        if let selectedProject = selectedProject {
            return selectedProject.tasks?.allObjects as? [Task] ?? []
        }
        return Array(tasks)
    }
    
    private var previewCount: Int {
        return getFilteredTimeEntries().count
    }
    
    private var previewTotals: (hours: Double, earnings: Double) {
        let entries = getFilteredTimeEntries()
        let hours = entries.reduce(0) { $0 + $1.duration() / 3600 }
        let earnings = entries.reduce(0) { $0 + $1.earnings() }
        return (hours, earnings)
    }
    
    private func getFilteredTimeEntries() -> [TimeEntry] {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        
        var predicates: [NSPredicate] = [
            NSPredicate(format: "startTime >= %@ AND startTime <= %@", startDate as NSDate, endDate as NSDate),
            NSPredicate(format: "endTime != nil")
        ]
        
        if let selectedCompany = selectedCompany {
            predicates.append(NSPredicate(format: "company == %@", selectedCompany))
        }
        
        if let selectedProject = selectedProject {
            predicates.append(NSPredicate(format: "project == %@", selectedProject))
        }
        
        if let selectedTask = selectedTask {
            predicates.append(NSPredicate(format: "task == %@", selectedTask))
        }
        
        request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: true)]
        
        do {
            return try viewContext.fetch(request)
        } catch {
            print("Error fetching time entries for export: \(error)")
            return []
        }
    }
    
    private func exportToCSV() {
        isExporting = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            let entries = getFilteredTimeEntries()
            let csvContent = generateCSV(from: entries)
            
            DispatchQueue.main.async {
                saveCSVFile(content: csvContent)
                isExporting = false
            }
        }
    }
    
    private func generateCSV(from entries: [TimeEntry]) -> String {
        var csv = "Date,Start Time,End Time,Duration (Hours),Company,Project,Subproject,Task,Rate ($/hr),Earnings ($)"
        
        if includeNotes {
            csv += ",Notes"
        }
        
        csv += "\n"
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm:ss"
        
        for entry in entries {
            guard let startTime = entry.startTime, let endTime = entry.endTime else { continue }
            
            let date = dateFormatter.string(from: startTime)
            let start = timeFormatter.string(from: startTime)
            let end = timeFormatter.string(from: endTime)
            let duration = entry.duration() / 3600
            let company = entry.company?.name ?? ""
            let project = entry.project?.name ?? ""
            let subproject = entry.subproject?.name ?? ""
            let task = entry.task?.name ?? ""
            let rate = entry.calculateRate()
            let earnings = entry.earnings()
            
            var row = "\(date),\(start),\(end),\(String(format: "%.2f", duration)),\(csvEscape(company)),\(csvEscape(project)),\(csvEscape(subproject)),\(csvEscape(task)),\(String(format: "%.2f", rate)),\(String(format: "%.2f", earnings))"
            
            if includeNotes {
                let notes = entry.notes ?? ""
                row += ",\(csvEscape(notes))"
            }
            
            csv += row + "\n"
        }
        
        return csv
    }
    
    private func csvEscape(_ string: String) -> String {
        if string.contains(",") || string.contains("\"") || string.contains("\n") {
            return "\"" + string.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return string
    }
    
    private func saveCSVFile(content: String) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType.commaSeparatedText]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        panel.nameFieldStringValue = "time_tracker_export_\(dateFormatter.string(from: Date())).csv"
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                do {
                    try content.write(to: url, atomically: true, encoding: .utf8)
                    exportMessage = "Export successful!\nFile saved to: \(url.path)"
                } catch {
                    exportMessage = "Export failed: \(error.localizedDescription)"
                }
            } else {
                exportMessage = "Export cancelled"
            }
            showingExportResult = true
        }
    }
}
