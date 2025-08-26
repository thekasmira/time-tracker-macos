import CoreData
import Foundation

struct PersistenceController {
    static let shared = PersistenceController()
    
    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        let sampleCompany = Company(context: viewContext)
        sampleCompany.uuid = UUID()
        sampleCompany.name = "Sample Company"
        sampleCompany.billableRate = 50.0
        sampleCompany.createdAt = Date()
        
        let sampleProject = Project(context: viewContext)
        sampleProject.uuid = UUID()
        sampleProject.name = "Sample Project"
        sampleProject.billableRate = 75.0
        sampleProject.company = sampleCompany
        sampleProject.createdAt = Date()
        
        let sampleTask = Task(context: viewContext)
        sampleTask.uuid = UUID()
        sampleTask.name = "Development"
        sampleTask.billableRate = 100.0
        sampleTask.isUniversal = false
        sampleTask.createdAt = Date()
        sampleTask.addToProjects(sampleProject)
        
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        
        return result
    }()
    
    let container: NSPersistentContainer
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "TimeTracker")
        
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    func save() {
        let context = container.viewContext
        
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
}

extension Company {
    func effectiveBillableRate() -> Double {
        return billableRate > 0 ? billableRate : 0
    }
}

extension Project {
    func effectiveBillableRate() -> Double {
        if billableRate > 0 {
            return billableRate
        }
        return company?.effectiveBillableRate() ?? 0
    }
}

extension Subproject {
    func effectiveBillableRate() -> Double {
        if billableRate > 0 {
            return billableRate
        }
        return project?.effectiveBillableRate() ?? 0
    }
}

extension Task {
    func effectiveBillableRate(for project: Project?, subproject: Subproject? = nil) -> Double {
        if billableRate > 0 {
            return billableRate
        }
        if let subproject = subproject {
            return subproject.effectiveBillableRate()
        }
        if let project = project {
            return project.effectiveBillableRate()
        }
        return 0
    }
}

extension TimeEntry {
    func calculateRate() -> Double {
        if let task = task {
            return task.effectiveBillableRate(for: project, subproject: subproject)
        }
        if let subproject = subproject {
            return subproject.effectiveBillableRate()
        }
        if let project = project {
            return project.effectiveBillableRate()
        }
        if let company = company {
            return company.effectiveBillableRate()
        }
        return 0
    }
    
    func duration() -> TimeInterval {
        guard let start = startTime else { return 0 }
        let end = endTime ?? Date()
        return end.timeIntervalSince(start)
    }
    
    func earnings() -> Double {
        return duration() / 3600 * calculateRate()
    }
}