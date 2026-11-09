#if os(iOS) || os(macOS)
@preconcurrency import CoreSpotlight
import Foundation
import SwiftData
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

extension Notification.Name {
    static let spotlightOpenItem = Notification.Name("spotlightOpenItem")
}

/// Maintains a private, on-device Spotlight index for the same records visible in
/// the app. Indexing is debounced because text editing can save on every keystroke.
@MainActor
final class SpotlightIndexer {
    static let shared = SpotlightIndexer()
#if os(macOS)
    private static let appThumbnailData: Data? = {
        let appIcon = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
        guard let tiff = appIcon.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff) else { return nil }
        return bitmap.representation(using: .png, properties: [:])
    }()
#endif
    private let index = CSSearchableIndex(name: "Interval")
    private var pendingWork: DispatchWorkItem?
    private var pendingClear = false
    private var pendingFull = false
    private var pendingTasks = Set<String>()
    private var pendingHabits = Set<String>()
    private var pendingLists = Set<String>()
    private var pendingItems = Set<String>()
    private var workerRunning = false
    private var workContext: ModelContext?
    private var pendingOpenTarget: (kind: String, id: String)?
    private var lastQueuedOpenKey: String?
    private var lastQueuedOpenDate = Date.distantPast

    private init() {}

    struct Changes {
        var tasks = Set<String>()
        var habits = Set<String>()
        var lists = Set<String>()
        var items = Set<String>()

        init(models: [any PersistentModel]) {
            for model in models {
                switch model {
                case let task as TaskItem: tasks.insert(task.id)
                case let habit as HabitItem: habits.insert(habit.id)
                case let list as ScratchpadList: lists.insert(list.id)
                case let item as ScratchpadItem: items.insert(item.id)
                default: break
                }
            }
        }

        var isEmpty: Bool { tasks.isEmpty && habits.isEmpty && lists.isEmpty && items.isEmpty }
    }

    private var enabled: Bool {
        UserDefaults.standard.object(forKey: "spotlightIndexingEnabled") as? Bool ?? true
    }

    func clear() {
        pendingWork?.cancel()
        pendingWork = nil
        pendingTasks.removeAll()
        pendingHabits.removeAll()
        pendingLists.removeAll()
        pendingItems.removeAll()
        pendingFull = false
        pendingClear = true
        startWorker()
    }

    /// Launch and re-enabling reconcile the index. Ordinary saves pass only
    /// changed identifiers so typing never re-fetches the entire store.
    func schedule(context: ModelContext, changes: Changes? = nil) {
        guard enabled else { return }
        if let changes, changes.isEmpty { return }
        workContext = context
        if let changes {
            pendingTasks.formUnion(changes.tasks)
            pendingHabits.formUnion(changes.habits)
            pendingLists.formUnion(changes.lists)
            pendingItems.formUnion(changes.items)
        } else {
            pendingFull = true
        }
        pendingWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.startWorker() }
        pendingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: work)
    }

    private func startWorker() {
        guard !workerRunning else { return }
        workerRunning = true
        Task { @MainActor in
            defer { workerRunning = false }
            while pendingClear || (enabled && (pendingFull || !pendingTasks.isEmpty || !pendingHabits.isEmpty || !pendingLists.isEmpty || !pendingItems.isEmpty)) {
                if pendingClear {
                    pendingClear = false
                    do { try await index.deleteAllSearchableItems() }
                    catch {
                        print("[Spotlight] Could not clear index: \(error)")
                        pendingClear = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in self?.startWorker() }
                        return
                    }
                    continue
                }
                guard let context = workContext else { return }
                let full = pendingFull
                let taskIDs = Array(pendingTasks)
                let habitIDs = Array(pendingHabits)
                let listIDs = Array(pendingLists)
                let itemIDs = Array(pendingItems)
                pendingFull = false
                pendingTasks.removeAll()
                pendingHabits.removeAll()
                pendingLists.removeAll()
                pendingItems.removeAll()
                do {
                    try await updateIndex(context: context, full: full, taskIDs: taskIDs,
                                          habitIDs: habitIDs, listIDs: listIDs, itemIDs: itemIDs)
                } catch {
                    // Never treat a failed fetch as an empty database. Reconcile on
                    // the next save or launch so a transient failure can recover.
                    print("[Spotlight] Index update failed: \(error)")
                    pendingFull = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in self?.startWorker() }
                    return
                }
            }
        }
    }

    private func updateIndex(context: ModelContext, full: Bool, taskIDs: [String],
                             habitIDs: [String], listIDs: [String], itemIDs: [String]) async throws {
        let tasks = try full ? context.fetch(FetchDescriptor<TaskItem>()) : (taskIDs.isEmpty ? [] : context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { taskIDs.contains($0.id) })))
        let habits = try full ? context.fetch(FetchDescriptor<HabitItem>()) : (habitIDs.isEmpty ? [] : context.fetch(FetchDescriptor<HabitItem>(predicate: #Predicate { habitIDs.contains($0.id) })))
        let lists = try full ? context.fetch(FetchDescriptor<ScratchpadList>()) : (listIDs.isEmpty ? [] : context.fetch(FetchDescriptor<ScratchpadList>(predicate: #Predicate { listIDs.contains($0.id) })))
        // A list rename changes the description of each item in that list.
        let items = try full ? context.fetch(FetchDescriptor<ScratchpadItem>()) : ((itemIDs.isEmpty && listIDs.isEmpty) ? [] : context.fetch(FetchDescriptor<ScratchpadItem>(predicate: #Predicate { itemIDs.contains($0.id) || listIDs.contains($0.listId) })))
        let parentIDs = Array(Set(items.map(\.listId)))
        let parentLists = try full ? lists : (parentIDs.isEmpty ? [] : context.fetch(FetchDescriptor<ScratchpadList>(predicate: #Predicate { parentIDs.contains($0.id) })))
        let listNames = Dictionary(parentLists.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })

        var searchable: [CSSearchableItem] = []
        searchable += tasks.filter { $0.deletedAt == nil }.map {
            makeItem(id: "task:\($0.id)", title: LinkTaskText.displayText(for: $0.text),
                     description: "\($0.intervalType) task", keywords: [$0.intervalType])
        }
        searchable += habits.filter { $0.deletedAt == nil }.map {
            makeItem(id: "habit:\($0.id)", title: $0.text,
                     description: "Habit · \($0.frequency)", keywords: ["Habit", $0.frequency])
        }
        searchable += lists.filter { $0.deletedAt == nil }.map {
            makeItem(id: "list:\($0.id)", title: $0.title,
                     description: "Scratchpad list", keywords: ["Scratchpad"])
        }
        searchable += items.filter { $0.deletedAt == nil }.map {
            makeItem(id: "scratch:\($0.id)", title: $0.text,
                     description: "Scratchpad · \(listNames[$0.listId] ?? "List")", keywords: ["Scratchpad"])
        }

        if full {
            try await index.deleteAllSearchableItems()
        } else {
            // Upserting an existing identifier replaces that entry. Delete only
            // requested records which are now missing or soft-deleted.
            let requestedIDs = taskIDs.map { "task:\($0)" } + habitIDs.map { "habit:\($0)" }
                + listIDs.map { "list:\($0)" } + itemIDs.map { "scratch:\($0)" }
            let presentIDs = Set(searchable.map(\.uniqueIdentifier))
            let deletedIDs = requestedIDs.filter { !presentIDs.contains($0) }
            if !deletedIDs.isEmpty { try await index.deleteSearchableItems(withIdentifiers: deletedIDs) }
        }
        if !searchable.isEmpty { try await index.indexSearchableItems(searchable) }
    }

    func handleOpenURL(_ url: URL) -> Bool {
        guard url.scheme == "interval", url.host == "spotlight" else { return false }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count >= 2 else { return false }
        queueOpenTarget(kind: parts[0], id: parts[1])
        return true
    }

    func handleSearchableItemActivity(_ activity: NSUserActivity) -> Bool {
        guard activity.activityType == CSSearchableItemActionType,
              let uniqueIdentifier = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
              let separator = uniqueIdentifier.firstIndex(of: ":") else { return false }
        let kind = String(uniqueIdentifier[..<separator])
        let id = String(uniqueIdentifier[uniqueIdentifier.index(after: separator)...])
        guard !kind.isEmpty, !id.isEmpty else { return false }
        queueOpenTarget(kind: kind, id: id)
        return true
    }

    private func queueOpenTarget(kind: String, id: String) {
        let key = "\(kind):\(id)"
        guard lastQueuedOpenKey != key || Date().timeIntervalSince(lastQueuedOpenDate) > 1 else { return }
        lastQueuedOpenKey = key
        lastQueuedOpenDate = Date()
        pendingOpenTarget = (kind, id)
        // Keep the target queued until ContentView consumes it. A one-turn
        // delay alone can still fire before the cold-launched window subscribes.
        DispatchQueue.main.async {
            guard self.pendingOpenTarget?.kind == kind,
                  self.pendingOpenTarget?.id == id else { return }
            NotificationCenter.default.post(
                name: .spotlightOpenItem,
                object: nil,
                userInfo: ["kind": kind, "id": id]
            )
        }
    }

    func consumePendingOpenTarget() -> (kind: String, id: String)? {
        defer { pendingOpenTarget = nil }
        return pendingOpenTarget
    }

    private func makeItem(id: String, title: String, description: String, keywords: [String]) -> CSSearchableItem {
        let attributes = CSSearchableItemAttributeSet(contentType: UTType.content)
        attributes.title = title
        attributes.displayName = title
        attributes.contentDescription = description
        attributes.keywords = keywords + title.split(separator: " ").map(String.init)
        attributes.url = URL(string: "interval://spotlight/\(id.replacingOccurrences(of: ":", with: "/"))")
#if os(macOS)
        // Cache the PNG once. Re-decoding and encoding the bundle icon for each
        // record makes large macOS Spotlight re-indexes needlessly CPU and memory heavy.
        attributes.thumbnailData = Self.appThumbnailData
#endif
        // Use the running product's bundle identity so Spotlight associates
        // indexed records with the app that created them (including Debug builds).
        let domainIdentifier = Bundle.main.bundleIdentifier ?? "chw.IntervalApp"
        return CSSearchableItem(uniqueIdentifier: id, domainIdentifier: domainIdentifier, attributeSet: attributes)
    }
}
#endif
