import SwiftUI
import CoreData

struct TaskManagementView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [
            NSSortDescriptor(keyPath: \Task.isUniversal, ascending: false),
            NSSortDescriptor(keyPath: \Task.name, ascending: true)
        ],
        animation: .default)
    private var allTasks: FetchedResults<Task>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.name, ascending: true)])
    private var projects: FetchedResults<Project>
    
    @State private var showingAddTask = false
    @State private var selectedTask: Task?
    @State private var searchText = ""
    @State private var selectedProjectFilter: Project?
    
    private var tasks: [Task] {
        var filteredTasks: [Task] = []
        
        // Always include universal tasks
        let universalTasks = allTasks.filter { $0.isUniversal }
        filteredTasks.append(contentsOf: universalTasks)
        
        // Add project-specific tasks
        if let selectedProject = selectedProjectFilter {
            // Add tasks that belong to the selected project
            let projectTasks = allTasks.filter { task in
                !task.isUniversal && (task.projects?.contains(selectedProject) == true)
            }
            filteredTasks.append(contentsOf: projectTasks)
        } else {
            // Add all non-universal tasks
            let nonUniversalTasks = allTasks.filter { !$0.isUniversal }
            filteredTasks.append(contentsOf: nonUniversalTasks)
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            filteredTasks = filteredTasks.filter { task in
                (task.name ?? "").localizedCaseInsensitiveContains(searchText) ||
                (task.notes ?? "").localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Sort: universal tasks first, then by name
        return filteredTasks.sorted { lhs, rhs in
            if lhs.isUniversal != rhs.isUniversal {
                return lhs.isUniversal && !rhs.isUniversal
            }
            return (lhs.name ?? "") < (rhs.name ?? "")
        }
    }
    
    private var emptyStateTitle: String {
        if !searchText.isEmpty || selectedProjectFilter != nil {
            return "NO MATCHING TASKS"
        } else {
            return "NO TASKS YET"
        }
    }
    
    private var emptyStateSubtitle: String {
        if !searchText.isEmpty || selectedProjectFilter != nil {
            return "Try different search terms or filters"
        } else {
            return "Click ADD TASK to get started"
        }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("TASKS")
                    .font(.custom("Monaco", size: 20))
                    .foregroundColor(Color(hex: "FF3A20"))
                    .fontWeight(.bold)
                
                Spacer()
                
                Button("ADD TASK") {
                    showingAddTask = true
                }
                .buttonStyle(RetroButtonStyleConfigurable())
            }
            
            VStack(spacing: 12) {
                HStack {
                    Text("SEARCH:")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    TextField("Search tasks...", text: $searchText)
                        .font(.custom("Monaco", size: 12))
                        .textFieldStyle(RetroTextFieldStyle())
                }
                
                HStack {
                    Text("FILTER BY PROJECT:")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    Picker("Project Filter", selection: $selectedProjectFilter) {
                        Text("All Projects + Universal").tag(Project?.none)
                        ForEach(projects) { project in
                            VStack(alignment: .leading) {
                                Text(project.name ?? "Unnamed Project")
                                if let companyName = project.company?.name {
                                    Text("(\(companyName))")
                                        .font(.caption2)
                                }
                            }
                            .tag(Project?.some(project))
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .font(.custom("Monaco", size: 12))
                    .frame(maxWidth: .infinity)
                    
                    if selectedProjectFilter != nil || !searchText.isEmpty {
                        Button("CLEAR FILTERS") {
                            selectedProjectFilter = nil
                            searchText = ""
                        }
                        .buttonStyle(RetroButtonStyleConfigurable(size: .small, color: .gray))
                    }
                }
                
                if selectedProjectFilter != nil {
                    HStack {
                        Text("SHOWING:")
                            .font(.custom("Monaco", size: 10))
                            .foregroundColor(.secondary)
                        Text("Universal tasks + tasks for \(selectedProjectFilter?.name ?? "selected project")")
                            .font(.custom("Monaco", size: 10))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                }
            }
            
            if tasks.isEmpty {
                VStack(spacing: 16) {
                    Text(emptyStateTitle)
                        .font(.custom("Monaco", size: 14))
                        .foregroundColor(.secondary)
                    
                    Text(emptyStateSubtitle)
                        .font(.custom("Monaco", size: 12))
                        .foregroundColor(.secondary)
                }
                .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(tasks) { task in
                            TaskRow(task: task) {
                                selectedTask = task
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "FEF9EF"))
        .sheet(isPresented: $showingAddTask) {
            AddEditTaskView()
        }
        .sheet(item: $selectedTask) { task in
            AddEditTaskView(task: task)
        }
    }
}

struct TaskRow: View {
    let task: Task
    let onTap: () -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(task.name ?? "Unnamed Task")
                            .font(.custom("Monaco", size: 14))
                            .fontWeight(.bold)
                            .foregroundColor(Color(hex: "FF3A20"))
                        
                        if task.isUniversal {
                            Text("UNIVERSAL")
                                .font(.custom("Monaco", size: 10))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 2)
                                .background(Color(hex: "FF3A20"))
                                .foregroundColor(.white)
                                .overlay(
                                    Rectangle()
                                        .stroke(.black, lineWidth: 1)
                                )
                        }
                    }
                    
                    if task.billableRate > 0 {
                        Text("Rate: $\(task.billableRate, specifier: "%.2f")/hour")
                            .font(.custom("Monaco", size: 12))
                            .foregroundColor(.secondary)
                    }
                    
                    if !task.isUniversal {
                        if let projects = task.projects?.allObjects as? [Project], !projects.isEmpty {
                            Text("Projects: \(projects.map { $0.name ?? "Unnamed" }.joined(separator: ", "))")
                                .font(.custom("Monaco", size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Spacer()
                
                VStack {
                    Button("EDIT") {
                        onTap()
                    }
                    .buttonStyle(RetroButtonStyleConfigurable(size: .small))
                    
                    Button("DELETE") {
                        deleteTask(task)
                    }
                    .buttonStyle(RetroButtonStyleConfigurable(size: .small, color: .red))
                }
            }
            
            if let notes = task.notes, !notes.isEmpty {
                Text(notes)
                    .font(.custom("Monaco", size: 10))
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
        }
        .padding()
        .background(Color.white.opacity(0.7))
        .overlay(
            Rectangle()
                .stroke(.black, lineWidth: 1)
        )
    }
    
    private func deleteTask(_ task: Task) {
        withAnimation {
            viewContext.delete(task)
            
            do {
                try viewContext.save()
            } catch {
                print("Error deleting task: \(error)")
            }
        }
    }
}

struct AddEditTaskView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.name, ascending: true)])
    private var projects: FetchedResults<Project>
    
    let task: Task?
    
    @State private var name = ""
    @State private var isUniversal = false
    @State private var selectedProjects = Set<Project>()
    @State private var billableRate = ""
    @State private var notes = ""
    
    init(task: Task? = nil) {
        self.task = task
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text(task == nil ? "ADD TASK" : "EDIT TASK")
                .font(.custom("Monaco", size: 18))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TASK NAME:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        TextField("Enter task name", text: $name)
                            .font(.custom("Monaco", size: 12))
                            .textFieldStyle(RetroTextFieldStyle())
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Toggle(isOn: $isUniversal) {
                                Text("UNIVERSAL TASK")
                                    .font(.custom("Monaco", size: 12))
                                    .fontWeight(.bold)
                            }
                            .toggleStyle(RetroToggleStyle())
                        }
                        
                        Text("Universal tasks can be used across all projects")
                            .font(.custom("Monaco", size: 10))
                            .foregroundColor(.secondary)
                    }
                    
                    if !isUniversal && !projects.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ASSIGN TO PROJECTS:")
                                .font(.custom("Monaco", size: 12))
                                .fontWeight(.bold)
                            
                            ForEach(projects) { project in
                                HStack {
                                    Toggle(isOn: Binding(
                                        get: { selectedProjects.contains(project) },
                                        set: { isOn in
                                            if isOn {
                                                selectedProjects.insert(project)
                                            } else {
                                                selectedProjects.remove(project)
                                            }
                                        }
                                    )) {
                                        VStack(alignment: .leading) {
                                            Text(project.name ?? "Unnamed Project")
                                                .font(.custom("Monaco", size: 12))
                                            if let companyName = project.company?.name {
                                                Text("Company: \(companyName)")
                                                    .font(.custom("Monaco", size: 10))
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                    }
                                    .toggleStyle(RetroToggleStyle())
                                }
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("BILLABLE RATE ($/hour):")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        TextField("Leave empty to inherit from project/company", text: $billableRate)
                            .font(.custom("Monaco", size: 12))
                            .textFieldStyle(RetroTextFieldStyle())
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("NOTES:")
                            .font(.custom("Monaco", size: 12))
                            .fontWeight(.bold)
                        
                        TextField("Optional notes", text: $notes, axis: .vertical)
                            .font(.custom("Monaco", size: 12))
                            .textFieldStyle(RetroTextFieldStyle())
                            .lineLimit(3...6)
                    }
                }
            }
            
            HStack(spacing: 12) {
                Button("CANCEL") {
                    dismiss()
                }
                .buttonStyle(RetroButtonStyleConfigurable(color: .gray))
                
                Button("SAVE") {
                    saveTask()
                }
                .buttonStyle(RetroButtonStyleConfigurable())
                .disabled(name.isEmpty || (!isUniversal && selectedProjects.isEmpty && !projects.isEmpty))
            }
        }
        .padding()
        .frame(width: 500, height: 600)
        .background(Color(hex: "FEF9EF"))
        .onAppear {
            if let task = task {
                name = task.name ?? ""
                isUniversal = task.isUniversal
                billableRate = task.billableRate > 0 ? String(format: "%.2f", task.billableRate) : ""
                notes = task.notes ?? ""
                
                if let taskProjects = task.projects?.allObjects as? [Project] {
                    selectedProjects = Set(taskProjects)
                }
            }
        }
    }
    
    private func saveTask() {
        let taskToSave = task ?? Task(context: viewContext)
        
        taskToSave.name = name
        taskToSave.isUniversal = isUniversal
        taskToSave.billableRate = Double(billableRate) ?? 0
        taskToSave.notes = notes.isEmpty ? nil : notes
        
        if !isUniversal {
            if let existingProjects = taskToSave.projects {
                taskToSave.removeFromProjects(existingProjects)
            }
            
            for project in selectedProjects {
                taskToSave.addToProjects(project)
            }
        } else {
            if let existingProjects = taskToSave.projects {
                taskToSave.removeFromProjects(existingProjects)
            }
        }
        
        if task == nil {
            taskToSave.uuid = UUID()
            taskToSave.createdAt = Date()
        }
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error saving task: \(error)")
        }
    }
}

struct RetroToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            Rectangle()
                .frame(width: 16, height: 16)
                .foregroundColor(configuration.isOn ? Color(hex: "FF3A20") : .white)
                .overlay(
                    Rectangle()
                        .stroke(.black, lineWidth: 2)
                )
                .overlay(
                    configuration.isOn ? 
                    Text("X")
                        .font(.custom("Monaco", size: 10))
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    : nil
                )
                .onTapGesture {
                    configuration.isOn.toggle()
                }
            
            configuration.label
                .font(.custom("Monaco", size: 12))
        }
    }
}
