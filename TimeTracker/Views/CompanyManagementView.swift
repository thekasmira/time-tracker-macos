import SwiftUI
import CoreData

struct CompanyManagementView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)],
        animation: .default)
    private var allCompanies: FetchedResults<Company>
    
    @State private var showingAddCompany = false
    @State private var selectedCompany: Company?
    @State private var searchText = ""
    
    private var companies: [Company] {
        if searchText.isEmpty {
            return Array(allCompanies)
        } else {
            return allCompanies.filter { company in
                (company.name ?? "").localizedCaseInsensitiveContains(searchText) ||
                (company.notes ?? "").localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("COMPANIES")
                    .font(.custom("Monaco", size: 20))
                    .foregroundColor(Color(hex: "FF3A20"))
                    .fontWeight(.bold)
                
                Spacer()
                
                Button("ADD COMPANY") {
                    showingAddCompany = true
                }
                .buttonStyle(RetroButtonStyleConfigurable())
            }
            
            HStack {
                Text("SEARCH:")
                    .font(.custom("Monaco", size: 12))
                    .fontWeight(.bold)
                
                TextField("Search companies...", text: $searchText)
                    .font(.custom("Monaco", size: 12))
                    .textFieldStyle(RetroTextFieldStyle())
            }
            
            if companies.isEmpty {
                VStack(spacing: 16) {
                    Text(searchText.isEmpty ? "NO COMPANIES YET" : "NO MATCHING COMPANIES")
                        .font(.custom("Monaco", size: 14))
                        .foregroundColor(.secondary)
                    
                    Text(searchText.isEmpty ? "Click ADD COMPANY to get started" : "Try a different search term")
                        .font(.custom("Monaco", size: 12))
                        .foregroundColor(.secondary)
                }
                .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(companies) { company in
                            CompanyRow(company: company) {
                                selectedCompany = company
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
        .sheet(isPresented: $showingAddCompany) {
            AddEditCompanyView()
        }
        .sheet(item: $selectedCompany) { company in
            AddEditCompanyView(company: company)
        }
    }
}

struct CompanyRow: View {
    let company: Company
    let onTap: () -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(company.name ?? "Unnamed Company")
                        .font(.custom("Monaco", size: 14))
                        .fontWeight(.bold)
                        .foregroundColor(Color(hex: "FF3A20"))
                    
                    if company.billableRate > 0 {
                        Text("Rate: $\(company.billableRate, specifier: "%.2f")/hour")
                            .font(.custom("Monaco", size: 12))
                            .foregroundColor(.secondary)
                    }
                    
                    if let projects = company.projects?.allObjects as? [Project] {
                        Text("Projects: \(projects.count)")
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
                        deleteCompany(company)
                    }
                    .buttonStyle(RetroButtonStyleConfigurable(size: .small, color: .red))
                }
            }
            
            if let notes = company.notes, !notes.isEmpty {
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
    
    private func deleteCompany(_ company: Company) {
        withAnimation {
            viewContext.delete(company)
            
            do {
                try viewContext.save()
            } catch {
                print("Error deleting company: \(error)")
            }
        }
    }
}

struct AddEditCompanyView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    let company: Company?
    
    @State private var name = ""
    @State private var billableRate = ""
    @State private var notes = ""
    
    init(company: Company? = nil) {
        self.company = company
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text(company == nil ? "ADD COMPANY" : "EDIT COMPANY")
                .font(.custom("Monaco", size: 18))
                .foregroundColor(Color(hex: "FF3A20"))
                .fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("COMPANY NAME:")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    TextField("Enter company name", text: $name)
                        .font(.custom("Monaco", size: 12))
                        .textFieldStyle(RetroTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("BILLABLE RATE ($/hour):")
                        .font(.custom("Monaco", size: 12))
                        .fontWeight(.bold)
                    
                    TextField("0.00", text: $billableRate)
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
            
            HStack(spacing: 12) {
                Button("CANCEL") {
                    dismiss()
                }
                .buttonStyle(RetroButtonStyleConfigurable(color: .gray))
                
                Button("SAVE") {
                    saveCompany()
                }
                .buttonStyle(RetroButtonStyleConfigurable())
                .disabled(name.isEmpty)
            }
        }
        .padding()
        .frame(width: 500, height: 350)
        .background(Color(hex: "FEF9EF"))
        .onAppear {
            if let company = company {
                name = company.name ?? ""
                billableRate = company.billableRate > 0 ? String(format: "%.2f", company.billableRate) : ""
                notes = company.notes ?? ""
            }
        }
    }
    
    private func saveCompany() {
        let companyToSave = company ?? Company(context: viewContext)
        
        companyToSave.name = name
        companyToSave.billableRate = Double(billableRate) ?? 0
        companyToSave.notes = notes.isEmpty ? nil : notes
        
        if company == nil {
            companyToSave.uuid = UUID()
            companyToSave.createdAt = Date()
        }
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error saving company: \(error)")
        }
    }
}

struct RetroTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(8)
            .background(Color.white)
            .overlay(
                Rectangle()
                    .stroke(.black, lineWidth: 2)
            )
    }
}

struct RetroButtonStyleConfigurable: ButtonStyle {
      enum Size {
          case normal, small
      }

      enum Color {
          case primary, gray, red

          var color: SwiftUI.Color {
              switch self {
              case .primary:
                  return SwiftUI.Color(hex: "FF3A20")
              case .gray:
                  return SwiftUI.Color.gray
              case .red:
                  return SwiftUI.Color.red
              }
          }
      }

      private let size: Size
      private let color: Color

      init(size: Size = .normal, color: Color = .primary) {
          self.size = size
          self.color = color
      }

      func makeBody(configuration: Configuration) -> some View {
          configuration.label
              .font(.custom("Monaco", size: size == .small ? 10 : 12))
              .foregroundColor(.white)
              .padding(.horizontal, size == .small ? 8 : 16)
              .padding(.vertical, size == .small ? 4 : 8)
              .background(color.color)
              .cornerRadius(0)
              .overlay(
                  Rectangle()
                      .stroke(.black, lineWidth: 2)
              )
              .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
              .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
      }
  }
