import SwiftUI
import CoreData

enum PayrollPeriod: String, CaseIterable {
    case weekly = "WEEKLY"
    case monthly = "MONTHLY"
}

struct PayrollView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var selectedPeriod: PayrollPeriod = .weekly
    @State private var currentDate = Date()
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("PAYROLL")
                    .font(.custom("Monaco", size: 20))
                    .foregroundColor(Color(hex: "FF3A20"))
                    .fontWeight(.bold)
                
                Spacer()
                
                Picker("Period", selection: $selectedPeriod) {
                    ForEach(PayrollPeriod.allCases, id: \.self) { period in
                        Text(period.rawValue).tag(period)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .frame(width: 200)
            }
            
            HStack {
                Button("◀") {
                    previousPeriod()
                }
                .buttonStyle(RetroButtonStyleConfigurable(size: .small))
                
                Text(periodTitle)
                    .font(.custom("Monaco", size: 16))
                    .fontWeight(.bold)
                    .frame(minWidth: 200)
                
                Button("▶") {
                    nextPeriod()
                }
                .buttonStyle(RetroButtonStyleConfigurable(size: .small))
            }
            
            PayrollContentView(
                period: selectedPeriod,
                date: currentDate
            )
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "FEF9EF"))
    }
    
    private var periodTitle: String {
        let formatter = DateFormatter()
        
        switch selectedPeriod {
        case .weekly:
            let startOfWeek = Calendar.current.dateInterval(of: .weekOfYear, for: currentDate)?.start ?? currentDate
            let endOfWeek = Calendar.current.date(byAdding: .day, value: 6, to: startOfWeek) ?? currentDate
            
            formatter.dateFormat = "MMM d"
            return "\(formatter.string(from: startOfWeek)) - \(formatter.string(from: endOfWeek)), \(Calendar.current.component(.year, from: currentDate))"
            
        case .monthly:
            formatter.dateFormat = "MMMM yyyy"
            return formatter.string(from: currentDate)
        }
    }
    
    private func previousPeriod() {
        switch selectedPeriod {
        case .weekly:
            currentDate = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: currentDate) ?? currentDate
        case .monthly:
            currentDate = Calendar.current.date(byAdding: .month, value: -1, to: currentDate) ?? currentDate
        }
    }
    
    private func nextPeriod() {
        switch selectedPeriod {
        case .weekly:
            currentDate = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: currentDate) ?? currentDate
        case .monthly:
            currentDate = Calendar.current.date(byAdding: .month, value: 1, to: currentDate) ?? currentDate
        }
    }
}

struct PayrollContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    let period: PayrollPeriod
    let date: Date
    
    @State private var timeEntries: [TimeEntry] = []
    @State private var payrollData: PayrollData?
    
    var body: some View {
        ScrollView {
            if let payrollData = payrollData {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(payrollData.dailyEntries.keys.sorted(), id: \.self) { day in
                        DailyPayrollSection(
                            date: day,
                            entries: payrollData.dailyEntries[day] ?? []
                        )
                    }
                    
                    Divider()
                        .background(.black)
                        .frame(height: 2)
                    
                    PayrollSummary(payrollData: payrollData)
                }
                .padding()
            } else {
                VStack(spacing: 16) {
                    Text("NO TIME ENTRIES")
                        .font(.custom("Monaco", size: 14))
                        .foregroundColor(.secondary)
                    
                    Text("No time entries found for this period")
                        .font(.custom("Monaco", size: 12))
                        .foregroundColor(.secondary)
                }
                .frame(maxHeight: .infinity)
            }
        }
        .onAppear {
            loadPayrollData()
        }
        .onChange(of: period) { oldValue, newValue in
            loadPayrollData()
        }
        .onChange(of: date) { oldValue, newValue in
            loadPayrollData()
        }
    }
    
    private func loadPayrollData() {
        let (startDate, endDate) = getPeriodRange()
        
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(
            format: "startTime >= %@ AND startTime < %@ AND endTime != nil",
            startDate as NSDate,
            endDate as NSDate
        )
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: true)]
        
        do {
            let entries = try viewContext.fetch(request)
            self.timeEntries = entries
            self.payrollData = PayrollData(entries: entries)
        } catch {
            print("Error fetching time entries: \(error)")
            self.timeEntries = []
            self.payrollData = nil
        }
    }
    
    private func getPeriodRange() -> (Date, Date) {
        let calendar = Calendar.current
        
        switch period {
        case .weekly:
            let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
            let endOfWeek = calendar.date(byAdding: .day, value: 7, to: startOfWeek) ?? date
            return (startOfWeek, endOfWeek)
            
        case .monthly:
            let startOfMonth = calendar.dateInterval(of: .month, for: date)?.start ?? date
            let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth) ?? date
            return (startOfMonth, endOfMonth)
        }
    }
}

struct DailyPayrollSection: View {
    let date: Date
    let entries: [TimeEntry]
    
    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(dayFormatter.string(from: date))
                .font(.custom("Monaco", size: 14))
                .fontWeight(.bold)
                .foregroundColor(Color(hex: "FF3A20"))
            
            ForEach(entries) { entry in
                PayrollEntryRow(entry: entry)
            }
            
            HStack {
                Spacer()
                let totalHours = entries.reduce(0) { $0 + $1.duration() / 3600 }
                let totalEarnings = entries.reduce(0) { $0 + $1.earnings() }
                
                Text("Daily Total: \(totalHours, specifier: "%.2f") hrs • $\(totalEarnings, specifier: "%.2f")")
                    .font(.custom("Monaco", size: 12))
                    .fontWeight(.bold)
                    .foregroundColor(Color(hex: "FF3A20"))
            }
            .padding(.top, 4)
        }
        .padding()
        .background(Color.white.opacity(0.5))
        .overlay(
            Rectangle()
                .stroke(.black, lineWidth: 1)
        )
    }
}

struct PayrollEntryRow: View {
    let entry: TimeEntry
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    if let startTime = entry.startTime {
                        Text(timeFormatter.string(from: startTime))
                            .font(.custom("Monaco", size: 10))
                    }
                    
                    Text("-")
                        .font(.custom("Monaco", size: 10))
                    
                    if let endTime = entry.endTime {
                        Text(timeFormatter.string(from: endTime))
                            .font(.custom("Monaco", size: 10))
                    }
                    
                    Spacer()
                }
                
                Text(entry.taskDescription)
                    .font(.custom("Monaco", size: 12))
                    .foregroundColor(Color(hex: "FF3A20"))
                
                if let notes = entry.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.custom("Monaco", size: 10))
                        .foregroundColor(.secondary)
                        .italic()
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(entry.duration() / 3600, specifier: "%.2f") hrs")
                    .font(.custom("Monaco", size: 10))
                    .fontWeight(.bold)
                
                Text("$\(entry.calculateRate(), specifier: "%.2f")/hr")
                    .font(.custom("Monaco", size: 10))
                    .foregroundColor(.secondary)
                
                Text("$\(entry.earnings(), specifier: "%.2f")")
                    .font(.custom("Monaco", size: 12))
                    .fontWeight(.bold)
                    .foregroundColor(Color(hex: "FF3A20"))
            }
        }
    }
}

struct PayrollSummary: View {
    let payrollData: PayrollData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PERIOD SUMMARY")
                .font(.custom("Monaco", size: 16))
                .fontWeight(.bold)
                .foregroundColor(Color(hex: "FF3A20"))
            
            VStack(alignment: .leading, spacing: 8) {
                Text("BY COMPANY:")
                    .font(.custom("Monaco", size: 12))
                    .fontWeight(.bold)
                
                ForEach(payrollData.companyTotals.keys.sorted(), id: \.self) { company in
                    if let total = payrollData.companyTotals[company] {
                        HStack {
                            Text("• \(company)")
                                .font(.custom("Monaco", size: 12))
                            
                            Spacer()
                            
                            Text("\(total.hours, specifier: "%.2f") hrs • $\(total.earnings, specifier: "%.2f")")
                                .font(.custom("Monaco", size: 12))
                                .fontWeight(.bold)
                        }
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("BY PROJECT:")
                    .font(.custom("Monaco", size: 12))
                    .fontWeight(.bold)
                
                ForEach(payrollData.projectTotals.keys.sorted(), id: \.self) { project in
                    if let total = payrollData.projectTotals[project] {
                        HStack {
                            Text("• \(project)")
                                .font(.custom("Monaco", size: 12))
                            
                            Spacer()
                            
                            Text("\(total.hours, specifier: "%.2f") hrs • $\(total.earnings, specifier: "%.2f")")
                                .font(.custom("Monaco", size: 12))
                                .fontWeight(.bold)
                        }
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("BY TASK:")
                    .font(.custom("Monaco", size: 12))
                    .fontWeight(.bold)
                
                ForEach(payrollData.taskTotals.keys.sorted(), id: \.self) { task in
                    if let total = payrollData.taskTotals[task] {
                        HStack {
                            Text("• \(task)")
                                .font(.custom("Monaco", size: 12))
                            
                            Spacer()
                            
                            Text("\(total.hours, specifier: "%.2f") hrs • $\(total.earnings, specifier: "%.2f")")
                                .font(.custom("Monaco", size: 12))
                                .fontWeight(.bold)
                        }
                    }
                }
            }
            
            Divider()
                .background(.black)
            
            HStack {
                Text("GRAND TOTAL:")
                    .font(.custom("Monaco", size: 14))
                    .fontWeight(.bold)
                    .foregroundColor(Color(hex: "FF3A20"))
                
                Spacer()
                
                Text("\(payrollData.totalHours, specifier: "%.2f") hrs • $\(payrollData.totalEarnings, specifier: "%.2f")")
                    .font(.custom("Monaco", size: 14))
                    .fontWeight(.bold)
                    .foregroundColor(Color(hex: "FF3A20"))
            }
        }
        .padding()
        .background(Color.white.opacity(0.7))
        .overlay(
            Rectangle()
                .stroke(.black, lineWidth: 2)
        )
    }
}

struct PayrollData {
    let dailyEntries: [Date: [TimeEntry]]
    let companyTotals: [String: Total]
    let projectTotals: [String: Total]
    let taskTotals: [String: Total]
    let totalHours: Double
    let totalEarnings: Double
    
    struct Total {
        let hours: Double
        let earnings: Double
    }
    
    init(entries: [TimeEntry]) {
        var dailyEntries: [Date: [TimeEntry]] = [:]
        var companyTotals: [String: Total] = [:]
        var projectTotals: [String: Total] = [:]
        var taskTotals: [String: Total] = [:]
        
        let calendar = Calendar.current
        
        for entry in entries {
            guard let startTime = entry.startTime else { continue }
            
            let dayStart = calendar.startOfDay(for: startTime)
            dailyEntries[dayStart, default: []].append(entry)
            
            let hours = entry.duration() / 3600
            let earnings = entry.earnings()
            
            if let companyName = entry.company?.name {
                let existing = companyTotals[companyName] ?? Total(hours: 0, earnings: 0)
                companyTotals[companyName] = Total(
                    hours: existing.hours + hours,
                    earnings: existing.earnings + earnings
                )
            }
            
            if let projectName = entry.project?.name {
                let existing = projectTotals[projectName] ?? Total(hours: 0, earnings: 0)
                projectTotals[projectName] = Total(
                    hours: existing.hours + hours,
                    earnings: existing.earnings + earnings
                )
            }
            
            if let taskName = entry.task?.name {
                let existing = taskTotals[taskName] ?? Total(hours: 0, earnings: 0)
                taskTotals[taskName] = Total(
                    hours: existing.hours + hours,
                    earnings: existing.earnings + earnings
                )
            }
        }
        
        self.dailyEntries = dailyEntries
        self.companyTotals = companyTotals
        self.projectTotals = projectTotals
        self.taskTotals = taskTotals
        self.totalHours = entries.reduce(0) { $0 + $1.duration() / 3600 }
        self.totalEarnings = entries.reduce(0) { $0 + $1.earnings() }
    }
}

extension TimeEntry {
    var taskDescription: String {
        var components: [String] = []
        
        if let company = company?.name {
            components.append(company)
        }
        
        if let project = project?.name {
            components.append(project)
        }
        
        if let subproject = subproject?.name {
            components.append(subproject)
        }
        
        if let task = task?.name {
            components.append(task)
        }
        
        return components.isEmpty ? "Untitled" : components.joined(separator: " → ")
    }
}
