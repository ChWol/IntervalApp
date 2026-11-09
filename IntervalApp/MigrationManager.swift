import Foundation
import SwiftData
import SwiftUI
import Combine
#if os(macOS)
import AppKit
#endif

struct Migration: Identifiable {
    let id = UUID()
    let source: String
    let dest: String
    var isFirstHourOfDay: Bool = false
}

@MainActor
class MigrationManager: ObservableObject {
    public static let shared = MigrationManager()
    
    @Published var currentMigration: Migration? = nil
    
    private enum StoreKey {
        static let lastHandledHour = "lastHandledHourMarker_v2"
        static let lastHandledDay = "lastHandledDayMarker_v2"
        static let lastHandledWeek = "lastHandledWeekMarker_v2"
        static let lastHandledMonth = "lastHandledMonthMarker_v2"
        static let lastHandledYear = "lastHandledYearMarker_v2"
        static let markersNeedSync = "migrationMarkersNeedSync_v1"
    }
    
    private var cancellables = Set<AnyCancellable>()
    private var hourTimer: AnyCancellable?
    private var scheduledDayStartHour: Int?
    private var scheduledDayStartMinute: Int?
    private var isFirstHourAfterDayMigration = false
    private var modelContext: ModelContext?
    /// Local transition markers must never bleed between accounts on a shared device.
    /// Tests deliberately leave this nil so their isolated defaults keys stay unchanged.
    private var accountId: String?
    /// A cached device must not roll over tasks until server rows and transition markers
    /// have both been fetched. Otherwise its old ordering gets a fresh timestamp.
    private var remoteStateReady = true

    func pauseUntilRemoteReconciled() {
        if accountId != nil { remoteStateReady = false }
    }
    private var pendingMarkerKey: String?
    private var pendingMarkerValue: String?

    private func markerForCurrentPeriod(_ key: String, at date: Date) -> String? {
        switch key {
        case StoreKey.lastHandledHour: return Self.hourFormatter.string(from: date)
        case StoreKey.lastHandledDay: return Self.dayFormatter.string(from: date)
        case StoreKey.lastHandledWeek: return Self.weekFormatter.string(from: date)
        case StoreKey.lastHandledMonth: return Self.monthFormatter.string(from: date)
        case StoreKey.lastHandledYear: return Self.yearFormatter.string(from: date)
        default: return nil
        }
    }

    func isCurrentMigrationFresh(at date: Date = Date()) -> Bool {
        guard currentMigration != nil else { return false }
        guard let key = pendingMarkerKey, let value = pendingMarkerValue else { return true }
        return markerForCurrentPeriod(key, at: date) == value
    }
    /// A transition action can be delivered again while its dismissal animates.
    /// Never commit the same displayed transition more than once.
    private var committedMigrationIds: [UUID] = []
    private var announceMigration: (Migration) -> Void = { migration in
        // Keep transition detection on the UI path cheap. NotificationCenter and audio
        // work can involve system services, so start them after SwiftUI has had a chance
        // to publish the transition sheet and process the triggering interaction.
        Task { @MainActor in
            let alreadyNotified = await NotificationManager.shared.wasBoundaryNotificationDelivered(for: migration)
            if !alreadyNotified {
                SoundManager.playTransitionChime()
                NotificationManager.shared.sendMigrationNotification(for: migration)
            }
            NotificationManager.shared.scheduleUpcomingBoundaryNotifications()
        }
    }
    
    private static let hourFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd-HH"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    
    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    
    private var dayStartHour: Int {
        if UserDefaults.standard.object(forKey: "dayStartHour") != nil {
            return UserDefaults.standard.integer(forKey: "dayStartHour")
        }
        return 6 // Default 6 AM as requested
    }
    
    private var dayStartMinute: Int {
        return UserDefaults.standard.integer(forKey: "dayStartMinute")
    }
    
    private static var weekFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy-'W'ww"
        f.locale = Locale(identifier: "en_US_POSIX")
        var cal = Calendar(identifier: .iso8601)
        let weekStart = UserDefaults.standard.string(forKey: "weekStartDay") ?? "Monday"
        cal.firstWeekday = (weekStart == "Sunday") ? 1 : 2
        cal.minimumDaysInFirstWeek = 4
        cal.timeZone = TimeZone.current
        f.calendar = cal
        f.timeZone = TimeZone.current
        return f
    }
    
    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    
    private static let yearFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    
    // MARK: - Synchronized Marker Storage (Local UserDefaults + Supabase user_metadata)
    
    func applyRemoteMarkers(_ markers: [String: String]) {
        var didUpdate = false
        let supportedKeys = Set([StoreKey.lastHandledHour, StoreKey.lastHandledDay,
                                 StoreKey.lastHandledWeek, StoreKey.lastHandledMonth,
                                 StoreKey.lastHandledYear])
        for (key, val) in markers {
            guard supportedKeys.contains(key), !val.isEmpty else { continue }
            let localKey = scopedKey(key)
            let local = UserDefaults.standard.string(forKey: localKey) ?? ""
            if val >= local {
                if val != local {
                    UserDefaults.standard.set(val, forKey: localKey)
                }
                didUpdate = true
            }
        }
        if didUpdate {
            // If another device already handled this migration, dismiss the active modal immediately!
            if let current = currentMigration {
                let now = Date()
                let currentYear = Self.yearFormatter.string(from: now)
                let currentMonth = Self.monthFormatter.string(from: now)
                let currentWeek = Self.weekFormatter.string(from: now)
                let currentDay = Self.dayFormatter.string(from: now)
                let currentHour = Self.hourFormatter.string(from: now)
                
                let lastHandledYear = getMarker(for: StoreKey.lastHandledYear, defaultVal: currentYear)
                let lastHandledMonth = getMarker(for: StoreKey.lastHandledMonth, defaultVal: currentMonth)
                let lastHandledWeek = getMarker(for: StoreKey.lastHandledWeek, defaultVal: currentWeek)
                let lastHandledDay = getMarker(for: StoreKey.lastHandledDay, defaultVal: currentDay)
                let lastHandledHour = getMarker(for: StoreKey.lastHandledHour, defaultVal: currentHour)
                
                var isAlreadyHandled = false
                if current.dest == HabitTaskLink.hourInterval && lastHandledHour == currentHour {
                    isAlreadyHandled = true
                } else if current.source == "1 Week" && current.dest == "1 Day" && lastHandledDay == currentDay {
                    isAlreadyHandled = true
                } else if current.source == "1 Month" && current.dest == "1 Week" && lastHandledWeek == currentWeek {
                    isAlreadyHandled = true
                } else if current.source == "1 Year" && current.dest == "1 Month" && lastHandledMonth == currentMonth {
                    isAlreadyHandled = true
                } else if current.source == "1 Year" && current.dest == "1 Year" && lastHandledYear == currentYear {
                    isAlreadyHandled = true
                }
                
                if isAlreadyHandled {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        self.currentMigration = nil
                    }
                }
            }
        }
    }
    
    private func getMarker(for key: String, defaultVal: String) -> String {
        UserDefaults.standard.string(forKey: scopedKey(key)) ?? defaultVal
    }
    
    private func setMarker(_ value: String, for key: String) {
        UserDefaults.standard.set(value, forKey: scopedKey(key))
        UserDefaults.standard.set(true, forKey: scopedKey(StoreKey.markersNeedSync))
        Task { @MainActor in
            await self.publishPendingMarkers()
        }
    }

    private func scopedKey(_ key: String) -> String {
        guard let accountId, !accountId.isEmpty else { return key }
        return "\(key).\(accountId)"
    }

    private func markerPayload() -> [String: String] {
        var allMarkers: [String: String] = [:]
        for k in [StoreKey.lastHandledHour, StoreKey.lastHandledDay, StoreKey.lastHandledWeek, StoreKey.lastHandledMonth, StoreKey.lastHandledYear] {
            if let v = UserDefaults.standard.string(forKey: scopedKey(k)) {
                allMarkers[k] = v
            }
        }
        return allMarkers
    }

    /// Retries marker publication on every normal sync until Supabase confirms it.
    func publishPendingMarkers() async {
        guard remoteStateReady else { return }
        let pendingKey = scopedKey(StoreKey.markersNeedSync)
        guard UserDefaults.standard.bool(forKey: pendingKey) else { return }
        if await SupabaseSyncManager.shared.updateUserMetadata(markerPayload()) {
            UserDefaults.standard.set(false, forKey: pendingKey)
        }
    }
    
    func startMonitoring(context: ModelContext) {
        self.modelContext = context
        self.accountId = SupabaseSyncManager.shared.userId
        remoteStateReady = accountId == nil
        cancellables.removeAll()
        hourTimer?.cancel()
        migrateLegacyMarkersToCurrentAccountIfNeeded()
        
        // Initial setup for first install
        let now = Date()
        if UserDefaults.standard.string(forKey: scopedKey(StoreKey.lastHandledHour)) == nil {
            setMarker(Self.hourFormatter.string(from: now), for: StoreKey.lastHandledHour)
            setMarker(Self.dayFormatter.string(from: now), for: StoreKey.lastHandledDay)
            setMarker(Self.weekFormatter.string(from: now), for: StoreKey.lastHandledWeek)
            setMarker(Self.monthFormatter.string(from: now), for: StoreKey.lastHandledMonth)
            setMarker(Self.yearFormatter.string(from: now), for: StoreKey.lastHandledYear)
        }
        
        // Check migrations on launch
        checkMigrations()
        
        // React when Supabase sync finishes pulling fresh remote tasks/habits.
        NotificationCenter.default.publisher(for: .syncMigrationMarkersDidComplete)
            .sink { [weak self] _ in
                self?.remoteStateReady = true
                self?.checkMigrations()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .sink { [weak self] _ in
                guard let self,
                      self.scheduledDayStartHour != self.dayStartHour || self.scheduledDayStartMinute != self.dayStartMinute else { return }
                self.scheduleNextHourTimer()
                self.checkMigrations()
            }
            .store(in: &cancellables)
            
        // Recheck and reschedule after sleep or a change to the wall clock.
        #if os(macOS)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .sink { [weak self] _ in self?.clockOrWakeChanged() }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
            .sink { [weak self] _ in self?.clockOrWakeChanged() }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: .NSSystemClockDidChange)
            .sink { [weak self] _ in self?.clockOrWakeChanged() }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: NSNotification.Name.NSSystemTimeZoneDidChange)
            .sink { [weak self] _ in self?.clockOrWakeChanged() }
            .store(in: &cancellables)
        #elseif os(iOS)
        NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
            .sink { [weak self] _ in self?.clockOrWakeChanged() }
            .store(in: &cancellables)
        #endif
        
        scheduleNextHourTimer()
    }

    private func migrateLegacyMarkersToCurrentAccountIfNeeded() {
        guard let accountId else { return }
        let migrationKey = "migrationMarkersScoped_v1.\(accountId)"
        guard !UserDefaults.standard.bool(forKey: migrationKey) else { return }
        for key in [StoreKey.lastHandledHour, StoreKey.lastHandledDay, StoreKey.lastHandledWeek,
                    StoreKey.lastHandledMonth, StoreKey.lastHandledYear] {
            let destination = scopedKey(key)
            if UserDefaults.standard.string(forKey: destination) == nil,
               let legacy = UserDefaults.standard.string(forKey: key) {
                UserDefaults.standard.set(legacy, forKey: destination)
            }
        }
        UserDefaults.standard.set(true, forKey: migrationKey)
    }
    
    private func scheduleNextHourTimer() {
        hourTimer?.cancel()
        let now = Date()
        let cal = Calendar.current
        guard let nextHour = cal.nextDate(after: now, matching: DateComponents(minute: 0, second: 0), matchingPolicy: .nextTime) else { return }
        let startHour = dayStartHour
        let startMinute = dayStartMinute
        scheduledDayStartHour = startHour
        scheduledDayStartMinute = startMinute
        let nextDayStart = cal.nextDate(after: now, matching: DateComponents(hour: startHour, minute: startMinute, second: 0), matchingPolicy: .nextTime)
        let nextBoundary = nextDayStart.map { min($0, nextHour) } ?? nextHour
        let interval = max(1.0, nextBoundary.timeIntervalSince(now))
        
        hourTimer = Just(())
            .delay(for: .seconds(interval), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                self.checkMigrations()
                self.scheduleNextHourTimer()
            }
    }

    private func clockOrWakeChanged() {
        for formatter in [Self.hourFormatter, Self.dayFormatter, Self.monthFormatter, Self.yearFormatter] {
            formatter.timeZone = .current
        }
        checkMigrations()
        scheduleNextHourTimer()
    }
    
    func checkMigrations() {
        guard remoteStateReady else { return }
        if currentMigration != nil && !isCurrentMigrationFresh() {
            currentMigration = nil
            pendingMarkerKey = nil
            pendingMarkerValue = nil
        }
        guard currentMigration == nil else { return }
        guard let _ = modelContext else { return }
        
        let now = Date()
        let hour = Calendar.current.component(.hour, from: now)
        
        let currentYear = Self.yearFormatter.string(from: now)
        let currentMonth = Self.monthFormatter.string(from: now)
        let currentWeek = Self.weekFormatter.string(from: now)
        let currentDay = Self.dayFormatter.string(from: now)
        let currentHour = Self.hourFormatter.string(from: now)
        
        let lastHandledYear = getMarker(for: StoreKey.lastHandledYear, defaultVal: currentYear)
        let lastHandledMonth = getMarker(for: StoreKey.lastHandledMonth, defaultVal: currentMonth)
        let lastHandledWeek = getMarker(for: StoreKey.lastHandledWeek, defaultVal: currentWeek)
        let lastHandledDay = getMarker(for: StoreKey.lastHandledDay, defaultVal: currentDay)
        let lastHandledHour = getMarker(for: StoreKey.lastHandledHour, defaultVal: currentHour)
        
        var pending: Migration? = nil
        var targetStoreKey: String? = nil
        var targetMarker: String? = nil
        
        let minute = Calendar.current.component(.minute, from: now)
        let isPastDayStart = (hour > dayStartHour) || (hour == dayStartHour && minute >= dayStartMinute)
        
        // Day, Week, Month, and Year migrations trigger at or after the configured day start time (default 06:00)
        // to avoid interrupting night work sessions.
        if isPastDayStart {
            if lastHandledYear != currentYear {
                pending = Migration(source: "1 Year", dest: "1 Year")
                targetStoreKey = StoreKey.lastHandledYear
                targetMarker = currentYear
            } else if lastHandledMonth != currentMonth {
                pending = Migration(source: "1 Year", dest: "1 Month")
                targetStoreKey = StoreKey.lastHandledMonth
                targetMarker = currentMonth
            } else if lastHandledWeek != currentWeek {
                pending = Migration(source: "1 Month", dest: "1 Week")
                targetStoreKey = StoreKey.lastHandledWeek
                targetMarker = currentWeek
            } else if lastHandledDay != currentDay {
                guard performBoundaryRollover(for: "1 Day") else { return }
                pending = Migration(source: "1 Week", dest: "1 Day")
                targetStoreKey = StoreKey.lastHandledDay
                targetMarker = currentDay
            }
        }
        
        if pending == nil && lastHandledHour != currentHour {
            pending = Migration(source: "1 Day", dest: HabitTaskLink.hourInterval, isFirstHourOfDay: isFirstHourAfterDayMigration)
            targetStoreKey = StoreKey.lastHandledHour
            targetMarker = currentHour
        }
        
        guard let migration = pending, let key = targetStoreKey, let marker = targetMarker else { return }
        
        let tasks = activeTasks()
        let sourceCount = tasks.filter { $0.intervalType == migration.source }.count
        let habitCount = migration.dest == HabitTaskLink.hourInterval ? selectableHabits(tasks: tasks).count : 0
        let reverseTasks = TaskAgingHelper.findLingeringTasks(for: migration, in: tasks)
        let reverseCount = reverseTasks.count
        
        if MigrationSchedule.shouldPresent(migration, sourceTaskCount: sourceCount, selectableHabitCount: habitCount, reverseTaskCount: reverseCount) {
            // Marker is set AFTER the user commits or skips, not here.
            // Store pending marker info so executeMigration/skipMigration can commit it.
            pendingMarkerKey = key
            pendingMarkerValue = marker
            announceMigration(migration)
            withAnimation(.easeInOut(duration: 0.2)) {
                currentMigration = migration
            }
            if migration.source == "1 Week" && migration.dest == "1 Day" {
                isFirstHourAfterDayMigration = true
            }
            if migration.dest == HabitTaskLink.hourInterval {
                isFirstHourAfterDayMigration = false
            }
        } else {
            // If the migration does not need to be presented, immediately commit the marker so it is not re-checked!
            setMarker(marker, for: key)
            if migration.source == "1 Week" && migration.dest == "1 Day" {
                presentFirstHourOfDay()
            } else {
                checkMigrations()
            }
        }
    }
    
    private func presentFirstHourOfDay() {
        cleanUpPreviousDayHabitTasks()
        let tasks = activeTasks()
        let sourceCount = tasks.filter { $0.intervalType == "1 Day" }.count
        let habitCount = selectableHabits(tasks: tasks).count
        let migration = Migration(source: "1 Day", dest: HabitTaskLink.hourInterval, isFirstHourOfDay: true)
        let reverseTasks = TaskAgingHelper.findLingeringTasks(for: migration, in: tasks)
        let reverseCount = reverseTasks.count
        let currentHour = Self.hourFormatter.string(from: Date())
        
        if MigrationSchedule.shouldPresent(migration, sourceTaskCount: sourceCount, selectableHabitCount: habitCount, reverseTaskCount: reverseCount) {
            pendingMarkerKey = StoreKey.lastHandledHour
            pendingMarkerValue = currentHour
            announceMigration(migration)
            withAnimation(.easeInOut(duration: 0.2)) {
                currentMigration = migration
            }
            isFirstHourAfterDayMigration = false
        } else {
            setMarker(currentHour, for: StoreKey.lastHandledHour)
        }
    }
    
    func executeMigration(migration: Migration,
                          selectedTaskIds: Set<String>,
                          selectedHabitIds: Set<String> = [],
                          selectedReverseTaskIds: Set<String> = []) {
        guard !committedMigrationIds.contains(migration.id) else { return }
        let wasPresented = currentMigration != nil
        if wasPresented {
            checkMigrations()
        }
        if wasPresented && currentMigration?.id != migration.id { return }
        if let currentMigration, currentMigration.id != migration.id { return }
        guard let context = modelContext else {
            currentMigration = nil
            return
        }
        guard PersistenceSafety.save(context, operation: "Preparing interval transition") else { return }
        
        // The marker is committed only after the corresponding model changes are durable.
        let hadPendingMarker = pendingMarkerKey != nil
        let markerToCommit = pendingMarkerKey.flatMap { key in pendingMarkerValue.map { (key, $0) } }
        
        let allTasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let allHabits = (try? context.fetch(FetchDescriptor<HabitItem>())) ?? []
        _ = HabitTaskLink.recoverGeneratedLinks(tasks: allTasks, habits: allHabits)
        let active = allTasks.filter { !$0.completed && $0.deletedAt == nil }
        
        var maxOrder = (active.filter { $0.intervalType == migration.dest }.map { $0.order }.max() ?? -1) + 1
        let now = Date()
        
        // 1. Forward Migration: Move selected tasks from source to dest
        for task in active where task.intervalType == migration.source {
            if selectedTaskIds.contains(task.id) {
                task.intervalType = migration.dest
                task.intervalEnteredAt = now
                task.order = maxOrder
                task.updatedAt = now
                maxOrder += 1
            }
            // Non-selected tasks stay in their source interval – they are NOT deleted.
        }
        
        // 2. Reverse Demotion: Move selected lingering tasks from dest to parent interval
        if let parent = TaskAgingHelper.parentInterval(for: migration.dest), !selectedReverseTaskIds.isEmpty {
            var parentMaxOrder = (active.filter { $0.intervalType == parent }.map { $0.order }.max() ?? -1) + 1
            for task in active where task.intervalType == migration.dest {
                if selectedReverseTaskIds.contains(task.id) {
                    task.intervalType = parent
                    task.intervalEnteredAt = now
                    task.order = parentMaxOrder
                    task.updatedAt = now
                    parentMaxOrder += 1
                }
            }
        }
        
        // 3. Habits to Hour Tasks
        var newHourHabitTasks: [TaskItem] = []
        if migration.dest == HabitTaskLink.hourInterval && !selectedHabitIds.isEmpty {
            let chosenHabits = allHabits.filter { selectedHabitIds.contains($0.id) }
            let hourHabitTasks = HabitTaskLink.makeHourTasks(
                for: chosenHabits,
                existingHourTasks: allTasks.filter { $0.intervalType == HabitTaskLink.hourInterval },
                startingOrder: maxOrder,
                now: now
            )
            for newTask in hourHabitTasks {
                context.insert(newTask)
            }
            newHourHabitTasks = hourHabitTasks
        }
        _ = DataIntegrityRepair.repairDuplicateHourHabitTasks(allTasks + newHourHabitTasks, now: now)
        
        guard PersistenceSafety.save(context, operation: "Saving interval transition") else {
            context.rollback()
            return
        }
        committedMigrationIds.append(migration.id)
        if committedMigrationIds.count > 32 { committedMigrationIds.removeFirst() }
        if let (key, value) = markerToCommit {
            setMarker(value, for: key)
            pendingMarkerKey = nil
            pendingMarkerValue = nil
        }
        SupabaseSyncManager.shared.push()
        
        let completedMigration = currentMigration
        withAnimation(.easeInOut(duration: 0.15)) {
            currentMigration = nil
        }
        
        if let completedMigration, completedMigration.source == "1 Week" && completedMigration.dest == "1 Day" {
            cleanUpPreviousDayHabitTasks()
            presentFirstHourOfDay()
        } else if hadPendingMarker {
            checkMigrations()
        }
    }
    
    func skipMigration(expectedMigrationId: UUID? = nil) {
        if currentMigration != nil { checkMigrations() }
        if let expectedMigrationId, currentMigration?.id != expectedMigrationId { return }
        guard currentMigration != nil else { return }
        // Commit the pending marker now that the user has skipped
        let hadPendingMarker = pendingMarkerKey != nil
        if let key = pendingMarkerKey, let value = pendingMarkerValue {
            setMarker(value, for: key)
            pendingMarkerKey = nil
            pendingMarkerValue = nil
        }
        
        let skipped = currentMigration
        withAnimation(.easeInOut(duration: 0.15)) {
            currentMigration = nil
        }
        
        if let skipped, skipped.source == "1 Week" && skipped.dest == "1 Day" {
            cleanUpPreviousDayHabitTasks()
            presentFirstHourOfDay()
        } else if hadPendingMarker {
            checkMigrations()
        }
    }

    func commitYearGoals(_ goals: [String]) {
        guard let context = modelContext else { return }
        guard PersistenceSafety.save(context, operation: "Preparing yearly goals") else { return }
        let hadPendingMarker = pendingMarkerKey != nil
        let markerToCommit = pendingMarkerKey.flatMap { key in pendingMarkerValue.map { (key, $0) } }

        let allTasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        var nextOrder = (allTasks.filter {
            $0.intervalType == "1 Year" && !$0.completed && $0.deletedAt == nil
        }.map(\.order).max() ?? -1) + 1
        for goal in goals {
            let trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            context.insert(TaskItem(text: trimmed, intervalType: "1 Year", order: nextOrder))
            nextOrder += 1
        }
        guard PersistenceSafety.save(context, operation: "Saving yearly goals") else {
            context.rollback()
            return
        }
        if let (key, value) = markerToCommit {
            setMarker(value, for: key)
            pendingMarkerKey = nil
            pendingMarkerValue = nil
        }
        SupabaseSyncManager.shared.push()
        currentMigration = nil
        if hadPendingMarker {
            checkMigrations()
        }
    }
    
    @discardableResult
    private func performBoundaryRollover(for targetInterval: String) -> Bool {
        // Rollover is intentionally restricted to the Day boundary (1 Hour -> 1 Day).
        // Higher horizons (Week, Month, Year) do NOT automatically pull tasks from subordinate lists.
        guard targetInterval == "1 Day" else { return true }
        guard let context = modelContext else { return false }
        guard PersistenceSafety.save(context, operation: "Preparing day rollover") else { return false }
        let allTasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let active = allTasks.filter { !$0.completed && $0.deletedAt == nil }
        let now = Date()
        var didModify = false
        
        let subordinateIntervals = [HabitTaskLink.hourInterval]
        
        // Collect tasks to roll over (excluding habit-linked tasks)
        let tasksToRollOver = active
            .filter { subordinateIntervals.contains($0.intervalType) && $0.habitId == nil }
            .sorted { $0.order == $1.order ? $0.id < $1.id : $0.order < $1.order }
        
        if !tasksToRollOver.isEmpty {
            // Shift existing tasks in the 1 Day list DOWN so rolled-over 1 Hour tasks appear on top
            let existingTargetTasks = active.filter { $0.intervalType == targetInterval }
                .sorted { $0.order == $1.order ? $0.id < $1.id : $0.order < $1.order }
            let rollOverCount = tasksToRollOver.count
            for existingTask in existingTargetTasks {
                existingTask.order += rollOverCount
                existingTask.updatedAt = now
            }
            
            // Place rolled-over tasks at the top with sequential order starting from 0
            for (index, task) in tasksToRollOver.enumerated() {
                task.intervalType = targetInterval
                task.intervalEnteredAt = now
                task.order = index
                task.updatedAt = now
            }
            didModify = true
        }
        
        // Also clean up any lingering temporary habit tasks from yesterday in 1 Hour
        for task in allTasks where task.intervalType == HabitTaskLink.hourInterval
            && task.habitId != nil && !task.completed && task.deletedAt == nil {
            task.deletedAt = now
            task.updatedAt = now
            didModify = true
        }
        
        if didModify {
            guard PersistenceSafety.save(context, operation: "Saving day rollover") else {
                context.rollback()
                return false
            }
            SupabaseSyncManager.shared.push()
        }
        return true
    }
    
    private func cleanUpPreviousDayHabitTasks() {
        guard let context = modelContext else { return }
        let all = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let now = Date()
        var didClean = false
        for task in all where task.intervalType == HabitTaskLink.hourInterval
            && task.habitId != nil && !task.completed && task.deletedAt == nil {
            task.deletedAt = now
            task.updatedAt = now
            didClean = true
        }
        if didClean {
            if PersistenceSafety.save(context) { SupabaseSyncManager.shared.push() }
        }
    }
    
    #if DEBUG
    func attachForTesting(context: ModelContext) {
        modelContext = context
        announceMigration = { _ in }
    }

    func setPendingMarkerForTesting(key: String, value: String) {
        pendingMarkerKey = key
        pendingMarkerValue = value
    }
    
    func testingPerformBoundaryRollover(for targetInterval: String) {
        _ = performBoundaryRollover(for: targetInterval)
    }
    #endif
    
    // MARK: - Live Data
    
    private func activeTasks() -> [TaskItem] {
        guard let context = modelContext else { return [] }
        let all = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        return all.filter { !$0.completed && $0.deletedAt == nil }
    }
    
    private func selectableHabits(tasks: [TaskItem]) -> [HabitItem] {
        guard let context = modelContext else { return [] }
        let habits = (try? context.fetch(FetchDescriptor<HabitItem>())) ?? []
        return HabitTaskLink.selectableHabits(
            from: habits,
            hourTasks: tasks.filter { $0.intervalType == HabitTaskLink.hourInterval }
        )
    }
}
