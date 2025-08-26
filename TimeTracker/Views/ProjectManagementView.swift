import SwiftUI
import CoreData

struct ProjectManagementView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.name, ascending: true)],
        animation: .default)
    private var allProjects: FetchedResults<Project>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)])
    private var companies: FetchedResults<Company>
    
    @State private var showingAddProject = false
    @State private var selectedProject: Project?
    @State private var searchText = ""
    @State private var selectedCompanyFilter: Company?
    
    private var projects: [Project] {
        var filteredProjects = Array(allProjects)
        
        // Filter by company if selected
        if let selectedCompany = selectedCompanyFilter {
            filteredProjects = filteredProjects.filter { $0.company == selectedCompany }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            filteredProjects = filteredProjects.filter { project in
                (project.name ?? "").localizedCaseInsensitiveContains(searchText) ||
                (project.notes ?? "").localizedCaseInsensitiveContains(searchText) ||
                (project.company?.name ?? "").localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return filteredProjects
    }
    
    private var emptyStateTitle: String {
        if !searchText.isEmpty || selectedCompanyFilter != nil {
            return "NO MATCHING PROJECTS"
        } else {
            return "NO PROJECTS YET"
        }
    }
    
    private var emptyStateSubtitle: String {
        if !searchText.isEmpty || selectedCompanyFilter != nil {
            return "Try different search terms or filters"
        } else {
            return "Click ADD PROJECT to get started"
        }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("PROJECTS")
                    .font(.custom("Monaco", size: 20))
                    .foregroundColor(Color(hex: "FF3A20"))
                    .fontWeight(.bold)
                
                Spacer()
                
                Button("ADD PROJECT") {
                    showingAddProject = true
                }
                .buttonStyle(RetroButtonStyleConfigurable())
            }
            
            VStack(spacing: 12) {
                HStack {
                    Text("SEARCH:")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    TextField("Search projects...", text: $searchText)
                        .font(.custom("Monaco", size: 12))
                        .textFieldStyle(RetroTextFieldStyle())
                }
                
                HStack {
                    Text("FILTER BY COMPANY:")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    Picker("Company Filter", selection: $selectedCompanyFilter) {
                        Text("All Companies").tag(Company?.none)
                        ForEach(companies) { company in
                            Text(company.name ?? "Unnamed Company").tag(Company?.some(company))
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .font(.custom("Monaco", size: 12))
                    .frame(maxWidth: .infinity)
                    
                    if selectedCompanyFilter != nil || !searchText.isEmpty {
                        Button("CLEAR FILTERS") {
                            selectedCompanyFilter = nil
                            searchText = ""
                        }
                        .buttonStyle(RetroButtonStyleConfigurable(size: .small, color: .gray))
                    }
                }
            }
            
            if projects.isEmpty {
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
                        ForEach(projects) { project in
                            ProjectRow(project: project) {
                                selectedProject = project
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
        .sheet(isPresented: $showingAddProject) {
            AddEditProjectView()
        }
        .sheet(item: $selectedProject) { project in
            AddEditProjectView(project: project)
        }
    }
}

struct ProjectRow: View {
    let project: Project
    let onTap: () -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name ?? "Unnamed Project")
                        .font(.custom("Monaco", size: 14))
                        .fontWeight(.bold)
                        .foregroundColor(Color(hex: "FF3A20"))
                    
                    if let companyName = project.company?.name {
                        Text("Company: \(companyName)")
                            .font(.custom("Monaco", size: 12))
                            .foregroundColor(.secondary)
                    }
                    
                    if project.billableRate > 0 {
                        Text("Rate: $\(project.billableRate, specifier: "%.2f")/hour")
                            .font(.custom("Monaco", size: 12))
                            .foregroundColor(.secondary)
                    } else if let companyRate = project.company?.billableRate, companyRate > 0 {
                        Text("Rate: $\(companyRate, specifier: "%.2f")/hour (inherited)")
                            .font(.custom("Monaco", size: 12))
                            .foregroundColor(.secondary)
                    }
                    
                    if let tasks = project.tasks?.allObjects as? [Task] {
                        Text("Tasks: \(tasks.count)")
                            .font(.custom("Monaco", size: 12))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                VStack {
                    Button("EDIT") {
                        onTap()
                    }
                    .buttonStyle(RetroButtonStyleConfigurable(size: .small))
                    
                    Button("DELETE") {
                        deleteProject(project)
                    }
                    .buttonStyle(RetroButtonStyleConfigurable(size: .small, color: .red))
                }
            }
            
            if let notes = project.notes, !notes.isEmpty {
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
    
    private func deleteProject(_ project: Project) {
        withAnimation {
            viewContext.delete(project)
            
            do {
                try viewContext.save()
            } catch {
                print("Error deleting project: \(error)")
            }
        }
    }
}

struct AddEditProjectView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)])
    private var companies: FetchedResults<Company>
    
    let project: Project?
    
    @State private var name = ""
    @State private var selectedCompany: Company?
    @State private var billableRate = ""
    @State private var notes = ""
    
    init(project: Project? = nil) {
        self.project = project
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text(project == nil ? "ADD PROJECT" : "EDIT PROJECT")
                .font(.custom("Monaco", size: 18))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("PROJECT NAME:")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    TextField("Enter project name", text: $name)
                        .font(.custom("Monaco", size: 12))
                        .textFieldStyle(RetroTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("COMPANY:")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    if companies.isEmpty {
                        Text("No companies available. Create a company first.")
                            .font(.custom("Monaco", size: 10))
                            .foregroundColor(.red)
                    } else {
                        Picker("Select Company", selection: $selectedCompany) {
                            Text("Select a company").tag(Company?.none)
                            ForEach(companies) { company in
                                Text(company.name ?? "Unnamed Company").tag(Company?.some(company))
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .font(.custom("Monaco", size: 12))
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("BILLABLE RATE ($/hour):")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    TextField("Leave empty to inherit from company", text: $billableRate)
                        .font(.custom("Monaco", size: 12))
                        .textFieldStyle(RetroTextFieldStyle())
                    
                    if let selectedCompany = selectedCompany, selectedCompany.billableRate > 0 {
                        Text("Company rate: $\(selectedCompany.billableRate, specifier: "%.2f")/hour")
                            .font(.custom("Monaco", size: 10))
                            .foregroundColor(.secondary)
                    }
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
            
            HStack(spacing: 12) {
                Button("CANCEL") {
                    dismiss()
                }
                .buttonStyle(RetroButtonStyleConfigurable(color: .gray))
                
                Button("SAVE") {
                    saveProject()
                }
                .buttonStyle(RetroButtonStyleConfigurable())
                .disabled(name.isEmpty || selectedCompany == nil)
            }
        }
        .padding()
        .frame(width: 450, height: 400)
        .background(Color(hex: "FEF9EF"))
        .onAppear {
            if let project = project {
                name = project.name ?? ""
                selectedCompany = project.company
                billableRate = project.billableRate > 0 ? String(format: "%.2f", project.billableRate) : ""
                notes = project.notes ?? ""
            }
        }
    }
    
    private func saveProject() {
        let projectToSave = project ?? Project(context: viewContext)
        
        projectToSave.name = name
        projectToSave.company = selectedCompany
        projectToSave.billableRate = Double(billableRate) ?? 0
        projectToSave.notes = notes.isEmpty ? nil : notes
        
        if project == nil {
            projectToSave.uuid = UUID()
            projectToSave.createdAt = Date()
        }
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error saving project: \(error)")
        }
    }
}
