import Foundation
import SwiftUI
import SwiftData
import Combine
import Network

extension Notification.Name {
    static let onboardingRegistrationReady = Notification.Name("onboardingRegistrationReady")
}

@MainActor
protocol HTTPDataTransport {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

struct URLSessionTransport: HTTPDataTransport {
    let session: URLSession

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await session.data(for: request)
    }

    static func production() -> URLSessionTransport {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 60
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        return URLSessionTransport(session: URLSession(configuration: config))
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let syncPullDidComplete = Notification.Name("syncPullDidComplete")
    static let syncMigrationMarkersDidComplete = Notification.Name("syncMigrationMarkersDidComplete")
    static let taskTextDidGrow = Notification.Name("taskTextDidGrow")
    static let focusNextTask = Notification.Name("focusNextTask")
}

// MARK: - Auth Models

struct AuthResponse: Codable {
    let access_token: String
    let refresh_token: String
    let token_type: String
    let expires_in: Int
    let user: AuthUser
}

struct AuthUser: Codable {
    let id: String
    let email: String?
}

struct AuthErrorResponse: Codable {
    let error: String?
    let error_code: String?
    let msg: String?
    let message: String?
    let error_description: String?
    
    var displayMessage: String {
        msg ?? message ?? error_description ?? error ?? "Unknown error"
    }
    
    /// True when the server explicitly rejected the credentials rather than failing to answer.
    var isInvalidGrant: Bool {
        let fields = [error, error_code, message, error_description, msg].compactMap { $0?.lowercased() }
        return fields.contains { $0.contains("invalid_grant") || $0.contains("refresh token") || $0.contains("invalid token") }
    }

    var isUserNotFound: Bool {
        let fields = [error, error_code, message, error_description, msg].compactMap { $0?.lowercased() }
        return fields.contains { $0.contains("user not found") || $0.contains("user does not exist") || $0.contains("email not found") }
    }
}

// MARK: - Supabase DTOs (for decoding)

// Every column is decoded optionally: one malformed or NULL field must never be able to
// take down the sync of an entire table.

private protocol SupabaseRowDTO { var id: String { get } }

struct SupabaseTaskDTO: Decodable, SupabaseRowDTO {
    let id: String
    let text: String?
    let completed: Bool?
    let created_at: String?
    let interval_type: String?
    var interval_entered_at: String? = nil
    let order: Int?
    let deleted_at: String?
    let completed_at: String?
    let habit_id: String?
    let user_id: String?
    let updated_at: String?
}

struct SupabaseHabitDTO: Decodable, SupabaseRowDTO {
    let id: String
    let text: String?
    let frequency: String?
    let streak: Int?
    let last_completed_date: String?
    let postponed_date: String?
    let completion_history: String?
    let order: Int?
    let deleted_at: String?
    let user_id: String?
    let updated_at: String?
    /// A missing server column and an explicit NULL mean different things.
    let hasPostponedDateColumn: Bool

    private enum CodingKeys: String, CodingKey {
        case id, text, frequency, streak, last_completed_date, postponed_date
        case completion_history, order, deleted_at, user_id, updated_at
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        text = try values.decodeIfPresent(String.self, forKey: .text)
        frequency = try values.decodeIfPresent(String.self, forKey: .frequency)
        streak = try values.decodeIfPresent(Int.self, forKey: .streak)
        last_completed_date = try values.decodeIfPresent(String.self, forKey: .last_completed_date)
        postponed_date = try values.decodeIfPresent(String.self, forKey: .postponed_date)
        hasPostponedDateColumn = values.contains(.postponed_date)
        completion_history = try values.decodeIfPresent(String.self, forKey: .completion_history)
        order = try values.decodeIfPresent(Int.self, forKey: .order)
        deleted_at = try values.decodeIfPresent(String.self, forKey: .deleted_at)
        user_id = try values.decodeIfPresent(String.self, forKey: .user_id)
        updated_at = try values.decodeIfPresent(String.self, forKey: .updated_at)
    }

    init(id: String, text: String?, frequency: String?, streak: Int?,
         last_completed_date: String?, postponed_date: String?, completion_history: String?,
         order: Int?, deleted_at: String?, user_id: String?, updated_at: String?,
         hasPostponedDateColumn: Bool = true) {
        self.id = id
        self.text = text
        self.frequency = frequency
        self.streak = streak
        self.last_completed_date = last_completed_date
        self.postponed_date = postponed_date
        self.completion_history = completion_history
        self.order = order
        self.deleted_at = deleted_at
        self.user_id = user_id
        self.updated_at = updated_at
        self.hasPostponedDateColumn = hasPostponedDateColumn
    }
}

struct SupabaseScratchpadListDTO: Decodable, SupabaseRowDTO {
    let id: String
    let title: String?
    let order: Int?
    let created_at: String?
    let deleted_at: String?
    let user_id: String?
    let updated_at: String?
}

struct SupabaseScratchpadItemDTO: Decodable, SupabaseRowDTO {
    let id: String
    let list_id: String?
    let text: String?
    let completed: Bool?
    let order: Int?
    let created_at: String?
    let deleted_at: String?
    let completed_at: String?
    let user_id: String?
    let updated_at: String?
}

struct ScratchpadMemberDTO: Codable, Identifiable {
    let id: String
    let list_id: String
    let owner_id: String
    let owner_email: String?
    let invited_email: String
    let member_user_id: String?
    let role: String?
    let created_at: String?
}

/// Wrapper that turns an undecodable row into `nil` instead of failing the whole array.
private struct FailableRow<T: Decodable>: Decodable {
    let value: T?
    
    init(from decoder: Decoder) {
        value = try? T(from: decoder)
    }
}

// MARK: - Supabase Sync Manager

@MainActor
class SupabaseSyncManager: ObservableObject {
    /// XCTest loads the app module in a separate process. Do not let that process
    /// read the user's real session keychain item just because a view references
    /// the shared manager during test discovery.
    static let shared = SupabaseSyncManager(
        loadStoredSession: ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
    )
    
    private let supabaseURL = "https://mrqgudqemlgdxnrqxqtk.supabase.co"
    private let supabaseKey = "sb_publishable_KV6DvqpKbl6wmMZvcwPczw_ID2hOShH"
    
    private enum StoreKey {
        static let accessToken = "sb_access_token"
        static let refreshToken = "sb_refresh_token"
        static let userId = "sb_user_id"
        static let userEmail = "sb_user_email"
        static let tokenExpiry = "sb_token_expiry"
        static let serverTimeOffset = "sb_server_time_offset"
        static let tombstones = "sb_tombstones"
    }

    private enum TokenAccount {
        static let access = "supabase-access-token"
        static let refresh = "supabase-refresh-token"
    }
    
    private let pollInterval: TimeInterval = 120
    private let debounceDelay: TimeInterval = 0.6
    /// Server rows are read in pages: PostgREST caps an unbounded select at 1000 rows.
    private let pageSize = 500
    private let upsertBatchSize = 200
    private let deleteBatchSize = 40
    private let maxPages = 400
    private let tokenRefreshLeeway: TimeInterval = 120
    
    @Published var isAuthenticated: Bool = false
    @Published var userEmail: String? = nil
    @Published var authError: String? = nil
    @Published var lastError: String? = nil
    @Published var signOutAlert: String? = nil
    @Published var isLoading: Bool = false
    @Published var isSyncing: Bool = false
    @Published var lastSyncedAt: Date? = nil
    @Published private(set) var onboardingCompletedForAccount = false
    private var onboardingCompletionPending = false
    
    var isConfigured: Bool { isAuthenticated }
    var sessionIdentifier: UUID { sessionGeneration }
    func isCurrentSession(_ identifier: UUID) -> Bool {
        isAuthenticated && sessionGeneration == identifier
    }
    
    private var accessToken: String? {
        didSet {
            persistSecureToken(accessToken, account: TokenAccount.access)
            UserDefaults.standard.removeObject(forKey: StoreKey.accessToken)
        }
    }
    private var refreshToken: String? {
        didSet {
            persistSecureToken(refreshToken, account: TokenAccount.refresh)
            UserDefaults.standard.removeObject(forKey: StoreKey.refreshToken)
        }
    }
    private(set) var userId: String? {
        didSet { UserDefaults.standard.set(userId, forKey: StoreKey.userId) }
    }
    private var accessTokenExpiry: Date? {
        didSet { UserDefaults.standard.set(accessTokenExpiry?.timeIntervalSince1970, forKey: StoreKey.tokenExpiry) }
    }
    
    private var modelContext: ModelContext?
    private var cancellables = Set<AnyCancellable>()
    private var debounceTimer: AnyCancellable?
    private var isSyncLoopRunning = false
    private var isSyncCycleRunning = false
    private var pendingSyncCycleRequested = false
    /// Invalidates delayed work when the authenticated account is cleared. Every scheduled
    /// sync captures this value, so work created for a previous account cannot run later.
    private var sessionGeneration = UUID()
    private var networkMonitor: NWPathMonitor?
    
    private var isPushing = false
    private var isPulling = false
    private var pendingPushRequested = false
    private var pendingPullRequested = false
    private var testingPersistenceSave: ((ModelContext) -> Bool)?
    
    private var refreshTask: Task<Bool, Never>?
    private var metadataUpdateTask: Task<Bool, Never>?
    private var pendingMetadataUpdates: [String: String] = [:]
    private var pendingLocalPurge = false
    private var reauthenticationRequired = false
    
    private var clock = ServerClock()
    private var ledger = TombstoneLedger()
    private var backoff = SyncBackoff()
    /// Off for test instances, which must not write to the real defaults.
    private var persistsLedger = true
    private var persistsSessionTokens = true
    
    /// Databases created before the habit link feature have no `habit_id` column. The column
    /// is dropped from the payload if the server rejects it, so an older schema degrades to
    /// device-local habit links instead of breaking every task push.
    private var tasksSupportHabitId = true
    private var tasksSupportIntervalEnteredAt = true
    /// Databases created before habit history was introduced do not have this
    /// column.  Keep syncing the rest of the habit row when that schema is
    /// encountered and transparently start sending history after migration.
    private var habitsSupportCompletionHistory = true
    private var habitsSupportPostponedDate = true
    /// A lightweight one-time backfill lets a client that previously talked to
    /// an old schema publish its local history immediately after the SQL
    /// migration, even when the habit's other fields are already synced.
    private var habitHistoryBackfillNeeded = true
    
    /// Rows missing from the previous server snapshot. A row must be absent twice in a row
    /// before it is deleted locally, so a single incomplete snapshot cannot destroy data.
    private var missingTaskIds = Set<String>()
    private var missingHabitIds = Set<String>()
    private var missingScratchpadListIds = Set<String>()
    private var missingScratchpadItemIds = Set<String>()
    
    private let transport: HTTPDataTransport
    
    private init(loadStoredSession: Bool = true, transport: HTTPDataTransport? = nil) {
        self.transport = transport ?? URLSessionTransport.production()
        let defaults = UserDefaults.standard
        if loadStoredSession {
            let accessMigration = SessionTokenMigration.select(
                secure: KeychainManager.shared.sessionToken(account: TokenAccount.access),
                legacy: defaults.string(forKey: StoreKey.accessToken),
                storeLegacySecurely: { KeychainManager.shared.saveSessionToken($0, account: TokenAccount.access) }
            )
            let refreshMigration = SessionTokenMigration.select(
                secure: KeychainManager.shared.sessionToken(account: TokenAccount.refresh),
                legacy: defaults.string(forKey: StoreKey.refreshToken),
                storeLegacySecurely: { KeychainManager.shared.saveSessionToken($0, account: TokenAccount.refresh) }
            )
            accessToken = accessMigration.token
            refreshToken = refreshMigration.token
            if accessMigration.legacyCanBeRemoved { defaults.removeObject(forKey: StoreKey.accessToken) }
            if refreshMigration.legacyCanBeRemoved { defaults.removeObject(forKey: StoreKey.refreshToken) }
        } else {
            accessToken = nil
            refreshToken = nil
        }
        userId = defaults.string(forKey: StoreKey.userId)
        userEmail = defaults.string(forKey: StoreKey.userEmail)
        isAuthenticated = accessToken != nil && userId != nil
        clock.offset = defaults.double(forKey: StoreKey.serverTimeOffset)
        if let expiry = defaults.object(forKey: StoreKey.tokenExpiry) as? Double {
            accessTokenExpiry = Date(timeIntervalSince1970: expiry)
        }
        ledger = TombstoneLedger.decode(from: defaults.data(forKey: StoreKey.tombstones))
    }

    private func persistSecureToken(_ token: String?, account: String) {
        guard persistsSessionTokens else { return }
        if let token {
            if !KeychainManager.shared.saveSessionToken(token, account: account) {
                lastError = "Secure session storage failed. Please sign in again."
            }
        } else {
            KeychainManager.shared.deleteSessionToken(account: account)
        }
    }

    // MARK: - Authentication
    
    struct SignUpResult {
        let success: Bool
        let requiresConfirmation: Bool
        let error: String?
    }
    
    @discardableResult
    func signUp(email: String, password: String) async -> SignUpResult {
        isLoading = true
        authError = nil
        defer { isLoading = false }
        
        guard let url = URL(string: "\(supabaseURL)/auth/v1/signup") else {
            return SignUpResult(success: false, requiresConfirmation: false, error: "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["email": email, "password": password])
        
        do {
            let (data, response) = try await transport.data(for: request)
            if let statusCode = (response as? HTTPURLResponse)?.statusCode, statusCode >= 400 {
                let err = try? JSONDecoder().decode(AuthErrorResponse.self, from: data)
                let msg = err?.displayMessage ?? "Registration failed (\(statusCode))"
                authError = msg
                return SignUpResult(success: false, requiresConfirmation: false, error: msg)
            }
            
            if let authResp = try? JSONDecoder().decode(AuthResponse.self, from: data), !authResp.access_token.isEmpty {
                let accepted = handleAuthSuccess(authResp, email: email)
                if accepted {
                    UserDefaults.standard.set(email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), forKey: "onboardingPendingEmail")
                    NotificationCenter.default.post(name: .onboardingRegistrationReady, object: nil)
                }
                return SignUpResult(success: accepted, requiresConfirmation: false, error: accepted ? nil : authError)
            } else {
                UserDefaults.standard.set(email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), forKey: "onboardingPendingEmail")
                return SignUpResult(success: true, requiresConfirmation: true, error: nil)
            }
        } catch {
            let msg = "Network error: \(error.localizedDescription)"
            authError = msg
            return SignUpResult(success: false, requiresConfirmation: false, error: msg)
        }
    }
    
    func signIn(email: String, password: String) async {
        isLoading = true
        authError = nil
        defer { isLoading = false }
        
        guard let url = URL(string: "\(supabaseURL)/auth/v1/token?grant_type=password") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["email": normalizedEmail, "password": password])
        
        do {
            let (data, response) = try await transport.data(for: request)
            if let statusCode = (response as? HTTPURLResponse)?.statusCode, statusCode >= 400 {
                if let err = try? JSONDecoder().decode(AuthErrorResponse.self, from: data) {
                    authError = err.isUserNotFound ? "This account no longer exists.".localized : err.displayMessage
                } else {
                    authError = "Login failed (\(statusCode))"
                }
                return
            }
            
            let authResp = try JSONDecoder().decode(AuthResponse.self, from: data)
            _ = handleAuthSuccess(authResp, email: normalizedEmail)
        } catch {
            authError = "Network error: \(error.localizedDescription)"
        }
    }
    
    func resetPassword(email: String) async -> (success: Bool, error: String?) {
        isLoading = true
        authError = nil
        defer { isLoading = false }
        
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmedEmail.isEmpty, trimmedEmail.contains("@") else {
            return (false, "Invalid email address".localized)
        }
        
        guard let url = URL(string: "\(supabaseURL)/auth/v1/recover") else {
            return (false, "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["email": trimmedEmail])
        
        do {
            let (data, response) = try await transport.data(for: request)
            if let statusCode = (response as? HTTPURLResponse)?.statusCode, statusCode >= 400 {
                if let err = try? JSONDecoder().decode(AuthErrorResponse.self, from: data) {
                    return (false, err.displayMessage)
                } else {
                    return (false, "Password recovery failed (\(statusCode))")
                }
            }
            return (true, nil)
        } catch {
            return (false, "Network error: \(error.localizedDescription)")
        }
    }
    
    private var recoveryAccessToken: String? = nil
    
    @discardableResult
    func handleIncomingURL(_ url: URL) -> Bool {
        let urlString = url.absoluteString
        guard urlString.contains("reset-password") || urlString.contains("recovery") || urlString.contains("access_token") else {
            return false
        }
        
        var tokenMap: [String: String] = [:]
        
        func collect(_ encodedPairs: String) {
            for pair in encodedPairs.split(separator: "&", omittingEmptySubsequences: true) {
                let pieces = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                guard pieces.count == 2 else { continue }
                let key = String(pieces[0]).removingPercentEncoding ?? String(pieces[0])
                let value = String(pieces[1]).removingPercentEncoding ?? String(pieces[1])
                tokenMap[key] = value
            }
        }
        if let fragment = url.fragment { collect(fragment) }
        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            for item in components.queryItems ?? [] {
                if let value = item.value { tokenMap[item.name] = value }
            }
        }
        
        if let token = tokenMap["access_token"] {
            // Keep as recoveryAccessToken so background doesn't prematurely switch to main tasks view!
            self.recoveryAccessToken = token
            if let refresh = tokenMap["refresh_token"] {
                self.refreshToken = refresh
            }
            if let expiresInStr = tokenMap["expires_in"], let expiresIn = Double(expiresInStr) {
                self.accessTokenExpiry = Date().addingTimeInterval(expiresIn)
            }
            
            #if os(macOS)
            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
                if let window = NSApp.windows.first(where: { $0.isVisible && !$0.isMiniaturized }) ?? NSApp.windows.first {
                    window.makeKeyAndOrderFront(nil)
                }
            }
            #endif
            
            // Trigger UI to show the password reset modal on top of AuthView
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .promptPasswordUpdate, object: nil)
            }
            return true
        }
        
        return false
    }
    
    func updateUserPassword(newPassword: String) async -> (success: Bool, error: String?) {
        guard let token = recoveryAccessToken ?? accessToken else {
            return (false, "Not authenticated")
        }
        guard newPassword.count >= 6 else {
            return (false, "Password must be at least 6 characters".localized)
        }
        
        guard let url = URL(string: "\(supabaseURL)/auth/v1/user") else {
            return (false, "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["password": newPassword])
        
        do {
            let (data, response) = try await transport.data(for: request)
            if let statusCode = (response as? HTTPURLResponse)?.statusCode, statusCode >= 400 {
                let body = String(data: data, encoding: .utf8) ?? ""
                if let errObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let errCode = errObj["error_code"] as? String, errCode == "same_password" {
                        return (false, "New password must be different from the old password".localized)
                    }
                    if let msg = errObj["msg"] as? String ?? errObj["message"] as? String ?? errObj["error_description"] as? String {
                        if msg.contains("different from the old password") {
                            return (false, "New password must be different from the old password".localized)
                        }
                        return (false, msg)
                    }
                }
                return (false, "Update failed (\(statusCode)): \(body)")
            }
            
            if let userResp = try? JSONDecoder().decode(AuthUser.self, from: data) {
                self.userId = userResp.id
                if let email = userResp.email {
                    self.userEmail = email
                    UserDefaults.standard.set(email, forKey: StoreKey.userEmail)
                }
            }
            
            // Successfully updated! Now authenticate and promote token
            if let recoveryToken = self.recoveryAccessToken {
                self.accessToken = recoveryToken
                self.recoveryAccessToken = nil
            }
            self.isAuthenticated = true
            
            return (true, nil)
        } catch {
            return (false, "Network error: \(error.localizedDescription)")
        }
    }
    
    func signOut() {
        Task { @MainActor in
            await signOutAsync()
        }
    }
    
    func signOutAsync() async {
        // 1. Cancel debounce timers
        debounceTimer?.cancel()
        debounceTimer = nil

        // Never treat an already-running operation as confirmation that remote
        // persistence succeeded. Purging under an active pull also lets that pull
        // write stale rows into the newly emptied context.
        guard !isPushing, !isPulling, !isSyncCycleRunning else {
            lastError = "Couldn't sign out while synchronization is still finishing. Please try again in a moment."
            signOutAlert = "Your changes are safe on this device. Let sync finish, then try signing out again.".localized
            return
        }
        
        // 2. Save any in-flight context state to disk
        if let ctx = modelContext {
            _ = PersistenceSafety.save(ctx)
        }
        
        // 3. Flush any pending unsynced changes to Supabase before purging local data
        var pushSucceeded = true
        if isAuthenticated {
            // A returning device with an active sync loop must reconcile before
            // any logout upload. Standalone contexts can still flush edits.
            pushSucceeded = isSyncLoopRunning
                ? await runSyncCycle(force: true)
                : await pushToSupabase()
        }
        
        // 4. Do not finish logout if any pending data failed to reach the server.
        // Retaining the session also retains the tombstone ledger and gives the
        // user a safe path to retry instead of losing the preserved rows at login.
        guard SignOutSafetyPolicy.canFinalize(
            isAuthenticated: isAuthenticated,
            syncSucceeded: pushSucceeded
        ) else {
            lastError = "Couldn't sign out because some changes are not synced yet. Please try again when connected."
            signOutAlert = "Unsaved changes are safe on this device. Connect to the internet so they can sync before signing out.".localized
            return
        }

        guard finalizeLocalSignOut() else {
            lastError = "Couldn't sign out because the local cache could not be safely cleared. Please try again."
            signOutAlert = "Your changes are safe on this device. Please try signing out again.".localized
            return
        }
    }

    @discardableResult
    private func finalizeLocalSignOut() -> Bool {
        if let ctx = modelContext {
            guard purgeLocalStore(context: ctx) else { return false }
        }
        else { pendingLocalPurge = true }
        invalidateScheduledSyncWork()
        accessToken = nil
        refreshToken = nil
        recoveryAccessToken = nil
        accessTokenExpiry = nil
        userId = nil
        userEmail = nil
        onboardingCompletedForAccount = false
        onboardingCompletionPending = false
        isAuthenticated = false
        reauthenticationRequired = false
        missingTaskIds.removeAll()
        missingHabitIds.removeAll()
        missingScratchpadListIds.removeAll()
        missingScratchpadItemIds.removeAll()
        ledger.removeAll()
        persistLedger()
        UserDefaults.standard.removeObject(forKey: StoreKey.userEmail)
        UserDefaults.standard.removeObject(forKey: StoreKey.accessToken)
        UserDefaults.standard.removeObject(forKey: StoreKey.refreshToken)
        UserDefaults.standard.removeObject(forKey: StoreKey.userId)
        UserDefaults.standard.removeObject(forKey: StoreKey.tokenExpiry)
        clearExternalAccountSurfaces()
        return true
    }

    private func invalidateScheduledSyncWork() {
        sessionGeneration = UUID()
        debounceTimer?.cancel()
        debounceTimer = nil
        pendingSyncCycleRequested = false
        pendingPushRequested = false
        pendingPullRequested = false
        isSyncLoopRunning = false
        cancellables.removeAll()
        networkMonitor?.cancel()
        networkMonitor = nil
        refreshTask?.cancel()
        refreshTask = nil
        metadataUpdateTask?.cancel()
        metadataUpdateTask = nil
        pendingMetadataUpdates.removeAll()
    }

    private func clearExternalAccountSurfaces() {
        #if os(iOS) || os(macOS)
        SpotlightIndexer.shared.clear()
        #endif
        #if os(iOS)
        WidgetSnapshotStore.clear()
        Task { @MainActor in await IntervalLiveActivityManager.shared.endAll() }
        #endif
    }
    
    @discardableResult
    func deleteAccount() async -> Bool {
        guard !isPushing, !isPulling, !isSyncCycleRunning else {
            lastError = "Account deletion is waiting for synchronization to finish."
            return false
        }
        guard isAuthenticated, userId != nil,
              let url = URL(string: "\(supabaseURL)/rest/v1/rpc/delete_interval_account") else {
            lastError = "Account deletion requires an authenticated session."
            return false
        }
        await ensureFreshToken()
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{}".utf8)

        guard let (data, response) = await authenticatedRequest(request),
              validate(response: response, data: data, action: "Delete account") else {
            lastError = lastError ?? "Account deletion failed. Your local data and session were preserved."
            return false
        }

        guard finalizeLocalSignOut() else {
            lastError = "The account was deleted, but the local cache could not be cleared. Please restart the app and try signing out again."
            return false
        }
        return true
    }

    
    @discardableResult
    private func handleAuthSuccess(_ response: AuthResponse, email: String) -> Bool {
        let transition = SessionIdentityPolicy.transition(
            isAuthenticated: isAuthenticated,
            currentUserId: userId,
            incomingUserId: response.user.id
        )
        guard transition != .rejectAccountSwitch else {
            authError = "Please finish signing out of the current account before signing into another one."
            return false
        }

        // A genuinely fresh login starts from an empty account-specific cache.
        // Reauthentication for the same account must retain pending local edits.
        if transition == .freshLogin {
            if let ctx = modelContext {
                guard purgeLocalStore(context: ctx) else {
                    authError = "Couldn't prepare the local cache for this account. Your existing data was preserved."
                    return false
                }
            }
            else { pendingLocalPurge = true }
        }
        onboardingCompletedForAccount = false
        onboardingCompletionPending = false
        if transition == .freshLogin {
            ledger.removeAll()
            persistLedger()
        }
        missingTaskIds.removeAll()
        missingHabitIds.removeAll()
        missingScratchpadListIds.removeAll()
        missingScratchpadItemIds.removeAll()
        
        applyTokens(response)
        userId = response.user.id
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        userEmail = normalizedEmail
        UserDefaults.standard.set(normalizedEmail, forKey: StoreKey.userEmail)
        isAuthenticated = true
        let shouldRestartAfterReauthentication = reauthenticationRequired
        reauthenticationRequired = false
        
        if let ctx = modelContext {
            if transition == .freshLogin || shouldRestartAfterReauthentication || !isSyncLoopRunning {
                startSync(context: ctx)
            } else {
                push()
            }
        }
        return true
    }
    
    private func applyTokens(_ response: AuthResponse) {
        accessToken = response.access_token
        refreshToken = response.refresh_token
        accessTokenExpiry = Date().addingTimeInterval(TimeInterval(response.expires_in))
    }
    
    /// Refreshes the access token before it expires. Concurrent callers share one request:
    /// Supabase rotates refresh tokens, so parallel refreshes would invalidate each other.
    @discardableResult
    private func refreshAccessToken() async -> Bool {
        if let inFlight = refreshTask {
            return await inFlight.value
        }
        guard let currentRefreshToken = refreshToken else { return false }
        
        let task = Task { @MainActor [weak self] () -> Bool in
            guard let self = self else { return false }
            return await self.performTokenRefresh(using: currentRefreshToken)
        }
        refreshTask = task
        let result = await task.value
        refreshTask = nil
        return result
    }
    
    private func performTokenRefresh(using currentRefreshToken: String) async -> Bool {
        guard let url = URL(string: "\(supabaseURL)/auth/v1/token?grant_type=refresh_token") else { return false }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["refresh_token": currentRefreshToken])
        
        do {
            let (data, response) = try await transport.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            
            if statusCode >= 400 {
                let err = try? JSONDecoder().decode(AuthErrorResponse.self, from: data)
                // Only a rejected token ends the session. A server or transport failure is
                // transient and must never sign the user out.
                if statusCode == 400 || statusCode == 401, err?.isInvalidGrant ?? true {
                    enterReauthenticationRequiredState()
                } else {
                    lastError = "Auth refresh failed (HTTP \(statusCode))"
                }
                return false
            }
            
            let authResp = try JSONDecoder().decode(AuthResponse.self, from: data)
            applyTokens(authResp)
            return true
        } catch {
            return false
        }
    }

    private func enterReauthenticationRequiredState() {
        invalidateScheduledSyncWork()
        accessToken = nil
        refreshToken = nil
        accessTokenExpiry = nil
        recoveryAccessToken = nil
        reauthenticationRequired = true
        isAuthenticated = false
        authError = "Your session expired. Sign in again to safely continue syncing."
        lastError = authError
    }
    
    private func ensureFreshToken() async {
        guard isAuthenticated, let expiry = accessTokenExpiry else { return }
        if expiry.timeIntervalSinceNow < tokenRefreshLeeway {
            await refreshAccessToken()
        }
    }
    
    // MARK: - User Metadata (Cross-Device Migration Markers)
    
    @discardableResult
    func updateUserMetadata(_ data: [String: String]) async -> Bool {
        pendingMetadataUpdates.merge(data) { _, newest in newest }
        if let metadataUpdateTask { return await metadataUpdateTask.value }
        let generation = sessionGeneration
        let task = Task { @MainActor [weak self] () -> Bool in
            guard let self else { return false }
            return await self.drainMetadataUpdates(expectedSession: generation)
        }
        metadataUpdateTask = task
        let result = await task.value
        metadataUpdateTask = nil
        return result
    }

    private func drainMetadataUpdates(expectedSession generation: UUID) async -> Bool {
        while !pendingMetadataUpdates.isEmpty {
            guard generation == sessionGeneration else { return false }
            let payload = pendingMetadataUpdates
            pendingMetadataUpdates.removeAll()
            guard await performUserMetadataUpdate(payload) else {
                pendingMetadataUpdates.merge(payload) { current, _ in current }
                return false
            }
        }
        return true
    }

    private func performUserMetadataUpdate(_ data: [String: String]) async -> Bool {
        guard isAuthenticated, let url = URL(string: "\(supabaseURL)/auth/v1/user") else { return false }
        await ensureFreshToken()
        guard let token = accessToken else { return false }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["data": data])
        
        guard let (respData, response) = try? await transport.data(for: request),
              let http = response as? HTTPURLResponse else { return false }
        guard http.statusCode == 200 else {
            let errStr = String(data: respData, encoding: .utf8) ?? ""
            print("[Sync] Failed to update user metadata (HTTP \(http.statusCode)): \(errStr)")
            return false
        }
        return true
    }

    func updateAccountSettings(showHabits: Bool, dayStartHour: Int, dayStartMinute: Int, weekStartDay: String) {
        Task { @MainActor in
            _ = await updateUserMetadata([
                "settings_show_habits": showHabits ? "true" : "false",
                "settings_day_start_hour": String(dayStartHour),
                "settings_day_start_minute": String(dayStartMinute),
                "settings_week_start_day": weekStartDay
            ])
        }
    }

    private func applyAccountSettings(_ metadata: [String: String]) {
        guard let show = metadata["settings_show_habits"], let hour = metadata["settings_day_start_hour"],
              let minute = metadata["settings_day_start_minute"], let week = metadata["settings_week_start_day"],
              let showValue = Bool(show), let hourValue = Int(hour), let minuteValue = Int(minute),
              (0..<24).contains(hourValue), [0, 15, 30, 45].contains(minuteValue), ["Monday", "Sunday"].contains(week) else { return }
        UserDefaults.standard.set(showValue, forKey: "showHabits")
        UserDefaults.standard.set(hourValue, forKey: "dayStartHour")
        UserDefaults.standard.set(minuteValue, forKey: "dayStartMinute")
        UserDefaults.standard.set(week, forKey: "weekStartDay")
    }
    
    func fetchUserMetadata() async -> [String: String]? {
        guard isAuthenticated, let url = URL(string: "\(supabaseURL)/auth/v1/user") else { return nil }
        await ensureFreshToken()
        guard let token = accessToken else { return nil }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        guard let (data, response) = try? await transport.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let userMeta = json["user_metadata"] as? [String: Any] else {
            return nil
        }
        
        var result: [String: String] = [:]
        for (k, v) in userMeta {
            if let str = v as? String {
                result[k] = str
            }
        }
        return result
    }

    func markOnboardingCompleted() {
        onboardingCompletedForAccount = true
        onboardingCompletionPending = true
        Task { @MainActor in
            if await updateUserMetadata(["onboarding_completed": "true"]) {
                self.onboardingCompletionPending = false
            } else {
                self.lastError = "Onboarding completion will be synced when the connection returns."
            }
        }
    }
    
    // MARK: - Sync Control
    
    func start(context: ModelContext) {
        self.modelContext = context
        
        if pendingLocalPurge {
            guard purgeLocalStore(context: context) else { return }
            pendingLocalPurge = false
        }
        
        guard isAuthenticated, !isSyncLoopRunning else { return }
        startSync(context: context)
    }
    
    private func startSync(context: ModelContext) {
        self.modelContext = context
        cancellables.removeAll()
        isSyncLoopRunning = true
        let generation = sessionGeneration
        let monitor = NWPathMonitor()
        networkMonitor = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            guard path.status == .satisfied else { return }
            Task { @MainActor in
                guard let self, self.isAuthenticated, self.sessionGeneration == generation else { return }
                _ = await self.runSyncCycle(force: true, expectedSession: generation)
            }
        }
        monitor.start(queue: DispatchQueue(label: "IntervalApp.sync.network"))
        
        // Pull on app foreground, and flush pending edits before the app is suspended.
        #if os(macOS)
        let activeNotification = NSApplication.didBecomeActiveNotification
        let inactiveNotification = NSApplication.willResignActiveNotification
        #elseif os(iOS)
        let activeNotification = UIApplication.didBecomeActiveNotification
        let inactiveNotification = UIApplication.didEnterBackgroundNotification
        #else
        let activeNotification = Notification.Name("WKApplicationDidBecomeActiveNotification")
        let inactiveNotification = Notification.Name("WKApplicationDidEnterBackgroundNotification")
        #endif
        
        NotificationCenter.default.publisher(for: activeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in _ = await self?.runSyncCycle(force: true, expectedSession: generation) }
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: inactiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in _ = await self?.runSyncCycle(force: true, expectedSession: generation) }
            }
            .store(in: &cancellables)
        
        // Reconcile first: a blind push can overwrite a newer edit from another device
        // before conflict resolution has compared their timestamps.
        Timer.publish(every: pollInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task { @MainActor in _ = await self?.runSyncCycle(force: false, expectedSession: generation) }
            }
            .store(in: &cancellables)
        
        // Initial sync
        Task { @MainActor in
            guard self.sessionGeneration == generation else { return }
            await ensureFreshToken()
            _ = await runSyncCycle(force: true, expectedSession: generation)
        }
    }
    
    /// Pull then push. Merge preserves genuinely newer unpublished local edits and queues
    /// them for upload, while stale cached rows first adopt the newer server version.
    @discardableResult
    private func runSyncCycle(force: Bool, expectedSession: UUID? = nil) async -> Bool {
        let generation = expectedSession ?? sessionGeneration
        guard isAuthenticated, generation == sessionGeneration else { return false }
        if isSyncCycleRunning {
            pendingSyncCycleRequested = true
            return false
        }
        if !force && !backoff.allowsAttempt() { return false }
        isSyncCycleRunning = true
        defer {
            isSyncCycleRunning = false
            if pendingSyncCycleRequested {
                pendingSyncCycleRequested = false
                Task { @MainActor in _ = await runSyncCycle(force: true, expectedSession: generation) }
            }
        }
        
        guard let taskSnapshot = await pullFromSupabase(expectedSession: generation),
              generation == sessionGeneration else { return false }
        await MigrationManager.shared.publishPendingMarkers()
        guard generation == sessionGeneration else { return false }
        if onboardingCompletionPending,
           await updateUserMetadata(["onboarding_completed": "true"]) {
            onboardingCompletionPending = false
        }
        guard generation == sessionGeneration else { return false }
        return await pushToSupabase(expectedSession: generation, taskSnapshot: taskSnapshot)
    }
    
    /// Immediately reconcile and publish (fire and forget).
    func push() {
        guard isAuthenticated else { return }
        debounceTimer?.cancel()
        let generation = sessionGeneration
        Task { @MainActor in _ = await runSyncCycle(force: true, expectedSession: generation) }
    }
    
    /// Debounced push for rapid typing (pushes shortly after the last keystroke)
    func pushDebounced() {
        guard isAuthenticated else { return }
        debounceTimer?.cancel()
        debounceTimer = Just(())
            .delay(for: .seconds(debounceDelay), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                let generation = self.sessionGeneration
                Task { @MainActor in _ = await self.runSyncCycle(force: true, expectedSession: generation) }
            }
    }
    
    /// Manual sync trigger (Push + Pull)
    @discardableResult
    func triggerManualSync() async -> Bool {
        guard isAuthenticated, modelContext != nil else { return false }
        return await runSyncCycle(force: true)
    }
    
    /// Permanently removes rows from the server. The ids are tombstoned first, so the delete
    /// is retried until the server confirms it and an in-flight pull can never bring them back.
    /// Call this *before* deleting the rows from the local store.
    func deleteRemote(table: String, ids: [String]) {
        stageRemoteDeletion(table: table, ids: ids)
        flushStagedRemoteDeletions()
    }

    func stageRemoteDeletion(table: String, ids: [String]) {
        guard !ids.isEmpty else { return }
        ledger.add(table: table, ids: ids)
        persistLedger()
    }

    func cancelStagedRemoteDeletion(table: String, ids: [String]) {
        ledger.remove(table: table, ids: ids)
        persistLedger()
    }

    func flushStagedRemoteDeletions() {
        guard isAuthenticated else { return }
        let generation = sessionGeneration
        Task { @MainActor in
            guard self.sessionGeneration == generation else { return }
            await ensureFreshToken()
            guard self.sessionGeneration == generation else { return }
            _ = await flushTombstones()
        }
    }
    
    // MARK: - Push to Supabase
    
    @discardableResult
    private func pushToSupabase(expectedSession: UUID? = nil, taskSnapshot: [String: SupabaseTaskDTO] = [:]) async -> Bool {
        let generation = expectedSession ?? sessionGeneration
        if isPushing {
            pendingPushRequested = true
            return false
        }
        guard isAuthenticated, generation == sessionGeneration,
              let context = modelContext, let uid = userId else { return false }
        
        isPushing = true
        isSyncing = true
        defer {
            isPushing = false
            isSyncing = isPulling
            if pendingPushRequested {
                pendingPushRequested = false
                Task { @MainActor in _ = await runSyncCycle(force: true, expectedSession: generation) }
            }
        }
        
        await ensureFreshToken()
        guard persist(context) else {
            backoff.recordFailure()
            return false
        }
        
        var succeeded = await flushTombstones()
        
        // Tasks
        let tasks = pushableTasks(context: context).filter { needsPush($0) }
        let existingTasks = tasks.filter { taskSnapshot[$0.id] != nil }
        let newTasks = tasks.filter { taskSnapshot[$0.id] == nil && $0.syncedAt == nil }
        // A previously synced row missing from the snapshot may have been deleted remotely.
        // Leave an offline edit pending rather than recreate the task or discard the edit.
        if existingTasks.count + newTasks.count != tasks.count {
            succeeded = false
        }
        for task in existingTasks {
            guard !task.isDeleted, generation == sessionGeneration,
                  let remote = taskSnapshot[task.id] else { continue }
            let id = task.id
            let stamp = task.updatedAt
            let payload = taskPayload(task, uid: uid)
            if let accepted = await writeTasks([payload], replacing: remote),
               accepted.contains(id), generation == sessionGeneration {
                if !task.isDeleted { task.syncedAt = stamp }
            } else {
                succeeded = false
            }
        }
        for batch in newTasks.chunked(into: upsertBatchSize) {
            guard generation == sessionGeneration else { return false }
            let chunk = batch.filter { !$0.isDeleted }
            let ids = chunk.map { $0.id }
            let stamps = chunk.map { $0.updatedAt }
            let payload = chunk.map { taskPayload($0, uid: uid) }
            guard let accepted = await writeTasks(payload), generation == sessionGeneration else {
                succeeded = false
                break
            }
            for (index, task) in chunk.enumerated() where !task.isDeleted {
                if accepted.contains(ids[index]) {
                    task.syncedAt = stamps[index]
                } else {
                    succeeded = false
                }
            }
        }

        // Habits
        let habits = pushableHabits(context: context)
        for chunk in habits.filter({ needsPush($0) || (habitHistoryBackfillNeeded && $0.completionHistoryJSON != "[]") }).chunked(into: upsertBatchSize) {
            let stamps = chunk.map { $0.updatedAt }
            let payload = chunk.map { habitPayload($0, uid: uid) }
            guard await upsert(table: SyncTable.habits, payload: payload) else {
                succeeded = false
                break
            }
            for (index, habit) in chunk.enumerated() {
                if !habit.isDeleted {
                    habit.syncedAt = stamps[index]
                }
            }
            habitHistoryBackfillNeeded = false
        }
        
        // Scratchpad Lists
        let scratchpadLists = pushableScratchpadLists(context: context, uid: uid)
        for chunk in scratchpadLists.filter({ needsPush($0) }).chunked(into: upsertBatchSize) {
            let stamps = chunk.map { $0.updatedAt }
            let payload = chunk.map { scratchpadListPayload($0, uid: uid) }
            if await upsert(table: SyncTable.scratchpadLists, payload: payload) {
                for (index, item) in chunk.enumerated() {
                    if !item.isDeleted {
                        item.syncedAt = stamps[index]
                    }
                }
            } else {
                succeeded = false
                break
            }
        }
        
        // Scratchpad Items
        let scratchpadItems = pushableScratchpadItems(context: context)
        for chunk in scratchpadItems.filter({ needsPush($0) }).chunked(into: upsertBatchSize) {
            let stamps = chunk.map { $0.updatedAt }
            let payload = chunk.map { scratchpadItemPayload($0, uid: uid) }
            if await upsert(table: SyncTable.scratchpadItems, payload: payload) {
                for (index, item) in chunk.enumerated() {
                    if !item.isDeleted {
                        item.syncedAt = stamps[index]
                    }
                }
            } else {
                succeeded = false
                break
            }
        }
        
        if !persist(context) { succeeded = false }
        
        if succeeded {
            noteSyncSuccess()
        } else {
            backoff.recordFailure()
        }
        return succeeded
    }
    
    /// Local housekeeping performed before every push: duplicate ids are collapsed, abandoned
    /// blank rows are removed, and blank editing placeholders are held back from the server.
    private func pushableTasks(context: ModelContext) -> [TaskItem] {
        _ = DataIntegrityRepair.repair(context)
        let byId = deduplicatedTasks(context: context)
        var pushable: [TaskItem] = []
        
        for task in byId.values {
            if ledger.contains(table: SyncTable.tasks, id: task.id) {
                // The row was destroyed for good; a copy reappearing locally is a stale echo.
                context.delete(task)
                continue
            }
            
            let isBlank = task.text.trimmingCharacters(in: .whitespaces).isEmpty
            if isBlank && task.deletedAt != nil {
                if task.syncedAt != nil {
                    deleteRemote(table: SyncTable.tasks, ids: [task.id])
                }
                context.delete(task)
                continue
            }
            // A blank row is an editing placeholder, not data.
            if isBlank { continue }
            
            pushable.append(task)
        }
        return pushable
    }
    
    private func pushableHabits(context: ModelContext) -> [HabitItem] {
        let byId = deduplicatedHabits(context: context)
        var pushable: [HabitItem] = []
        
        for habit in byId.values {
            if ledger.contains(table: SyncTable.habits, id: habit.id) {
                context.delete(habit)
                continue
            }
            if habit.text.trimmingCharacters(in: .whitespaces).isEmpty {
                if habit.syncedAt != nil {
                    deleteRemote(table: SyncTable.habits, ids: [habit.id])
                }
                context.delete(habit)
                continue
            }
            pushable.append(habit)
        }
        return pushable
    }
    
    private func pushableScratchpadLists(context: ModelContext, uid: String) -> [ScratchpadList] {
        guard let all = try? context.fetch(FetchDescriptor<ScratchpadList>()) else { return [] }
        var result: [ScratchpadList] = []
        for list in all {
            if ledger.contains(table: SyncTable.scratchpadLists, id: list.id) {
                context.delete(list)
                continue
            }
            // Members may edit items in a shared list, but list ownership/title remains
            // controlled by the owner. Never rewrite the owner's row as the member.
            if let ownerId = list.ownerId, ownerId != uid { continue }
            if !list.title.trimmingCharacters(in: .whitespaces).isEmpty || list.deletedAt != nil {
                result.append(list)
            }
        }
        return result
    }
    
    private func pushableScratchpadItems(context: ModelContext) -> [ScratchpadItem] {
        guard let all = try? context.fetch(FetchDescriptor<ScratchpadItem>()) else { return [] }
        let validListIds = Set(((try? context.fetch(FetchDescriptor<ScratchpadList>())) ?? []).map(\.id))
        var result: [ScratchpadItem] = []
        for item in all {
            if ledger.contains(table: SyncTable.scratchpadItems, id: item.id) {
                context.delete(item)
                continue
            }
            guard validListIds.contains(item.listId) else { continue }
            if !item.text.trimmingCharacters(in: .whitespaces).isEmpty || item.deletedAt != nil {
                result.append(item)
            }
        }
        return result
    }
    
    // Explicit dictionary payloads guarantee key symmetry across the array (PostgREST PGRST102).
    private func taskPayload(_ task: TaskItem, uid: String) -> [String: Any] {
        var payload: [String: Any] = [
            "id": task.id,
            "text": task.text,
            "completed": task.completed,
            "created_at": SyncTimestamp.format(task.createdAt),
            "interval_type": task.intervalType,
            "interval_entered_at": task.intervalEnteredAt.map { SyncTimestamp.format($0) } ?? NSNull(),
            "order": task.order,
            "deleted_at": task.deletedAt.map { SyncTimestamp.format($0) } ?? NSNull(),
            "completed_at": task.completedAt.map { SyncTimestamp.format($0) } ?? NSNull(),
            "user_id": uid,
            "updated_at": SyncTimestamp.format(clock.toServer(task.updatedAt))
        ]
        if tasksSupportHabitId {
            payload["habit_id"] = task.habitId ?? NSNull()
        }
        if !tasksSupportIntervalEnteredAt { payload.removeValue(forKey: "interval_entered_at") }
        return payload
    }
    
    private func habitPayload(_ habit: HabitItem, uid: String) -> [String: Any] {
        var payload: [String: Any] = [
            "id": habit.id,
            "text": habit.text,
            "frequency": habit.frequency,
            "streak": habit.streak,
            "last_completed_date": habit.lastCompletedDate.map { SyncTimestamp.format($0) } ?? NSNull(),
            "postponed_date": habit.postponedDate.map { SyncTimestamp.format($0) } ?? NSNull(),
            "order": habit.order,
            "deleted_at": habit.deletedAt.map { SyncTimestamp.format($0) } ?? NSNull(),
            "user_id": uid,
            "updated_at": SyncTimestamp.format(clock.toServer(habit.updatedAt))
        ]
        if habitsSupportCompletionHistory {
            payload["completion_history"] = habit.completionHistoryJSON
        }
        if !habitsSupportPostponedDate { payload.removeValue(forKey: "postponed_date") }
        return payload
    }
    
    private func scratchpadListPayload(_ list: ScratchpadList, uid: String) -> [String: Any] {
        [
            "id": list.id,
            "title": list.title,
            "order": list.order,
            "created_at": SyncTimestamp.format(list.createdAt),
            "deleted_at": list.deletedAt.map { SyncTimestamp.format($0) } ?? NSNull(),
            "user_id": uid,
            "updated_at": SyncTimestamp.format(clock.toServer(list.updatedAt))
        ]
    }
    
    private func scratchpadItemPayload(_ item: ScratchpadItem, uid: String) -> [String: Any] {
        [
            "id": item.id,
            "list_id": item.listId,
            "text": item.text,
            "completed": item.completed,
            "order": item.order,
            "created_at": SyncTimestamp.format(item.createdAt),
            "deleted_at": item.deletedAt.map { SyncTimestamp.format($0) } ?? NSNull(),
            "completed_at": item.completedAt.map { SyncTimestamp.format($0) } ?? NSNull(),
            "user_id": uid,
            "updated_at": SyncTimestamp.format(clock.toServer(item.updatedAt))
        ]
    }
    
    private func needsPush(_ item: ScratchpadList) -> Bool {
        guard let synced = item.syncedAt else { return true }
        return item.updatedAt > synced
    }
    
    private func needsPush(_ item: ScratchpadItem) -> Bool {
        guard let synced = item.syncedAt else { return true }
        return item.updatedAt > synced
    }
    
    // MARK: - Pull from Supabase
    
    @discardableResult
    private func pullFromSupabase(expectedSession: UUID? = nil) async -> [String: SupabaseTaskDTO]? {
        let generation = expectedSession ?? sessionGeneration
        if isPulling {
            pendingPullRequested = true
            return nil
        }
        guard isAuthenticated, generation == sessionGeneration,
              let context = modelContext, let uid = userId else { return nil }
        
        isPulling = true
        isSyncing = true
        defer {
            isPulling = false
            isSyncing = isPushing
            if pendingPullRequested {
                pendingPullRequested = false
                Task { @MainActor in _ = await pullFromSupabase(expectedSession: generation) }
            }
        }
        
        await ensureFreshToken()
        
        // Both snapshots must be complete before anything is merged: a partial snapshot must
        // never be mistaken for rows having been deleted elsewhere.
        guard let remoteTasks: [SupabaseTaskDTO] = await fetchAll(table: SyncTable.tasks, uid: uid),
              let remoteHabits: [SupabaseHabitDTO] = await fetchAll(table: SyncTable.habits, uid: uid),
              let remoteScratchpadLists: [SupabaseScratchpadListDTO] = await fetchAll(table: SyncTable.scratchpadLists, uid: uid, filterByUserId: false),
              let remoteScratchpadItems: [SupabaseScratchpadItemDTO] = await fetchAll(table: SyncTable.scratchpadItems, uid: uid, filterByUserId: false) else {
            backoff.recordFailure()
            return nil
        }
        guard generation == sessionGeneration, userId == uid, isAuthenticated else { return nil }
        
        _ = mergeRemoteTasks(remoteTasks, context: context, uid: uid)
        _ = mergeRemoteHabits(remoteHabits, context: context, uid: uid)
        let localTasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let localHabits = (try? context.fetch(FetchDescriptor<HabitItem>())) ?? []
        _ = HabitTaskLink.recoverGeneratedLinks(tasks: localTasks, habits: localHabits)
        _ = DataIntegrityRepair.repairDuplicateHourHabitTasks(localTasks)
        _ = HabitTaskLink.removePostponedHourTasks(tasks: localTasks, habits: localHabits)
        _ = HabitTaskLink.reconcileCompletion(tasks: localTasks, habits: localHabits)
        _ = mergeRemoteScratchpadLists(remoteScratchpadLists, context: context, uid: uid)
        let authorizedRemoteListIds = Set(remoteScratchpadLists.compactMap { dto in
            dto.user_id == nil ? nil : dto.id
        })
        _ = mergeRemoteScratchpadItems(remoteScratchpadItems, authorizedListIds: authorizedRemoteListIds,
                                       context: context, uid: uid)
        
        guard persist(context) else {
            backoff.recordFailure()
            return nil
        }
        noteSyncSuccess()
        
        if let metadata = await fetchUserMetadata() {
            applyAccountSettings(metadata)
            MigrationManager.shared.applyRemoteMarkers(metadata)
            let remoteCompleted = metadata["onboarding_completed"] == "true"
            if remoteCompleted { onboardingCompletionPending = false }
            onboardingCompletedForAccount = remoteCompleted || onboardingCompletionPending
            NotificationCenter.default.post(name: .syncMigrationMarkersDidComplete, object: nil)
        }
        
        NotificationCenter.default.post(name: .syncPullDidComplete, object: nil)
        
        // The enclosing sync cycle publishes any local winner after this merge returns.
        return Dictionary(remoteTasks.filter { $0.user_id == nil || $0.user_id == uid }
            .map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
    
    private func mergeRemoteTasks(_ dtos: [SupabaseTaskDTO], context: ModelContext, uid: String) -> Bool {
        var needsFollowupPush = false
        var localById = deduplicatedTasks(context: context)
        var orphanRemoteIds: [String] = []
        var remoteIds = Set<String>()
        
        for dto in dtos {
            if let owner = dto.user_id, owner != uid { continue }
            remoteIds.insert(dto.id)
            
            if ledger.contains(table: SyncTable.tasks, id: dto.id) {
                if let stale = localById.removeValue(forKey: dto.id) { context.delete(stale) }
                continue
            }
            
            let text = (dto.text ?? "").trimmingCharacters(in: .whitespaces)
            if text.isEmpty {
                // Blank rows never belong on the server; drop the copy unless it is a live
                // placeholder on this device.
                if localById[dto.id] == nil { orphanRemoteIds.append(dto.id) }
                continue
            }
            
            let remoteStamp = SyncTimestamp.parse(dto.updated_at).map { clock.toLocal($0) }
            
            if let existing = localById[dto.id] {
                let lifecycleAdvanced = MergePolicy.shouldAdoptRemoteTaskLifecycle(
                    remoteUpdatedAt: remoteStamp,
                    remoteCompleted: dto.completed == true,
                    remoteDeleted: dto.deleted_at != nil,
                    localCompleted: existing.completed,
                    localDeleted: existing.deletedAt != nil,
                    localSyncedAt: existing.syncedAt
                )
                let outcome: MergeOutcome
                if lifecycleAdvanced, let remoteStamp {
                    outcome = .adoptRemote(remoteStamp)
                } else {
                    outcome = MergePolicy.resolve(remoteUpdatedAt: remoteStamp,
                                                  localUpdatedAt: existing.updatedAt,
                                                  localSyncedAt: existing.syncedAt)
                }
                switch outcome {
                case .adoptRemote(let stamp):
                    assign(text, to: existing, \.text)
                    assign(dto.completed ?? existing.completed, to: existing, \.completed)
                    assign(DataIntegrityRepair.safeInterval(dto.interval_type), to: existing, \.intervalType)
                    if let enteredAt = SyncTimestamp.parse(dto.interval_entered_at) {
                        assign(Optional(enteredAt), to: existing, \.intervalEnteredAt)
                    }
                    assign(dto.order ?? existing.order, to: existing, \.order)
                    assign(SyncTimestamp.parse(dto.created_at) ?? existing.createdAt, to: existing, \.createdAt)
                    assign(SyncTimestamp.parse(dto.deleted_at), to: existing, \.deletedAt)
                    assign(SyncTimestamp.parse(dto.completed_at), to: existing, \.completedAt)
                    // A link is only ever adopted, never cleared: a database without the
                    // habit_id column reports nil for every row and would otherwise wipe the
                    // links held on this device.
                    if let remoteHabitId = dto.habit_id {
                        assign(Optional(remoteHabitId), to: existing, \.habitId)
                    }
                    // The row now *is* the server's version, timestamp included, so the next
                    // pull finds nothing left to do.
                    assign(stamp, to: existing, \.updatedAt)
                    assign(Optional(stamp), to: existing, \.syncedAt)
                case .republishLocal:
                    // Keep the last acknowledged version for dirty tasks. A subsequent
                    // pull uses it to distinguish an unseen completion from a local restore.
                    if !needsPush(existing) { existing.syncedAt = nil }
                    needsFollowupPush = true
                case .keepLocalAndPush:
                    needsFollowupPush = true
                case .keepLocal:
                    break
                }
            } else {
                let task = TaskItem(text: text, intervalType: DataIntegrityRepair.safeInterval(dto.interval_type), order: dto.order ?? 0)
                task.id = dto.id
                task.completed = dto.completed ?? false
                task.createdAt = SyncTimestamp.parse(dto.created_at) ?? Date()
                task.intervalEnteredAt = SyncTimestamp.parse(dto.interval_entered_at)
                task.deletedAt = SyncTimestamp.parse(dto.deleted_at)
                task.completedAt = SyncTimestamp.parse(dto.completed_at)
                task.habitId = dto.habit_id
                task.updatedAt = remoteStamp ?? Date()
                task.syncedAt = remoteStamp
                context.insert(task)
                localById[dto.id] = task
                if remoteStamp == nil { needsFollowupPush = true }
            }
        }
        
        missingTaskIds = pruneVanished(
            localById.filter { !remoteIds.contains($0.key) && !needsPush($0.value) },
            previouslyMissing: missingTaskIds,
            context: context
        )
        
        if !orphanRemoteIds.isEmpty {
            deleteRemote(table: SyncTable.tasks, ids: orphanRemoteIds)
        }
        return needsFollowupPush
    }
    
    private func mergeRemoteHabits(_ dtos: [SupabaseHabitDTO], context: ModelContext, uid: String) -> Bool {
        var needsFollowupPush = false
        var localById = deduplicatedHabits(context: context)
        var orphanRemoteIds: [String] = []
        var remoteIds = Set<String>()
        
        for dto in dtos {
            if let owner = dto.user_id, owner != uid { continue }
            remoteIds.insert(dto.id)
            
            if ledger.contains(table: SyncTable.habits, id: dto.id) {
                if let stale = localById.removeValue(forKey: dto.id) { context.delete(stale) }
                continue
            }
            
            let text = (dto.text ?? "").trimmingCharacters(in: .whitespaces)
            if text.isEmpty {
                if localById[dto.id] == nil { orphanRemoteIds.append(dto.id) }
                continue
            }
            
            let remoteStamp = SyncTimestamp.parse(dto.updated_at).map { clock.toLocal($0) }
            
            if let existing = localById[dto.id] {
                switch MergePolicy.resolve(remoteUpdatedAt: remoteStamp,
                                           localUpdatedAt: existing.updatedAt,
                                           localSyncedAt: existing.syncedAt) {
                case .adoptRemote(let stamp):
                    assign(text, to: existing, \.text)
                    assign(dto.frequency ?? existing.frequency, to: existing, \.frequency)
                    assign(dto.streak ?? existing.streak, to: existing, \.streak)
                    assign(SyncTimestamp.parse(dto.last_completed_date), to: existing, \.lastCompletedDate)
                    if dto.hasPostponedDateColumn {
                        assign(SyncTimestamp.parse(dto.postponed_date), to: existing, \.postponedDate)
                    }
                    assign(dto.completion_history ?? existing.completionHistoryJSON, to: existing, \.completionHistoryJSON)
                    assign(dto.order ?? existing.order, to: existing, \.order)
                    assign(SyncTimestamp.parse(dto.deleted_at), to: existing, \.deletedAt)
                    assign(stamp, to: existing, \.updatedAt)
                    assign(Optional(stamp), to: existing, \.syncedAt)
                case .republishLocal:
                    existing.syncedAt = nil
                    needsFollowupPush = true
                case .keepLocalAndPush:
                    needsFollowupPush = true
                case .keepLocal:
                    break
                }
            } else {
                let habit = HabitItem(text: text, frequency: dto.frequency ?? "Daily", order: dto.order ?? 0)
                habit.id = dto.id
                habit.streak = dto.streak ?? 0
                habit.lastCompletedDate = SyncTimestamp.parse(dto.last_completed_date)
                habit.postponedDate = SyncTimestamp.parse(dto.postponed_date)
                habit.completionHistoryJSON = dto.completion_history ?? "[]"
                habit.deletedAt = SyncTimestamp.parse(dto.deleted_at)
                habit.updatedAt = remoteStamp ?? Date()
                habit.syncedAt = remoteStamp
                context.insert(habit)
                localById[dto.id] = habit
                if remoteStamp == nil { needsFollowupPush = true }
            }
        }
        
        missingHabitIds = pruneVanished(
            localById.filter { !remoteIds.contains($0.key) && !needsPush($0.value) },
            previouslyMissing: missingHabitIds,
            context: context
        )
        
        if !orphanRemoteIds.isEmpty {
            deleteRemote(table: SyncTable.habits, ids: orphanRemoteIds)
        }
        return needsFollowupPush
    }
    
    private func mergeRemoteScratchpadLists(_ dtos: [SupabaseScratchpadListDTO], context: ModelContext, uid: String) -> Bool {
        var needsFollowupPush = false
        guard let all = try? context.fetch(FetchDescriptor<ScratchpadList>()) else { return false }
        var localById = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var remoteIds = Set<String>()
        
        for dto in dtos {
            guard let remoteOwner = dto.user_id, !remoteOwner.isEmpty else { continue }
            remoteIds.insert(dto.id)
            let title = (dto.title ?? "").trimmingCharacters(in: .whitespaces)
            let remoteStamp = SyncTimestamp.parse(dto.updated_at).map { clock.toLocal($0) }
            
            if let existing = localById[dto.id] {
                switch MergePolicy.resolve(remoteUpdatedAt: remoteStamp, localUpdatedAt: existing.updatedAt, localSyncedAt: existing.syncedAt) {
                case .adoptRemote(let stamp):
                    assign(title, to: existing, \.title)
                    assign(dto.order ?? existing.order, to: existing, \.order)
                    assign(Optional(remoteOwner), to: existing, \.ownerId)
                    assign(SyncTimestamp.parse(dto.created_at) ?? existing.createdAt, to: existing, \.createdAt)
                    assign(SyncTimestamp.parse(dto.deleted_at), to: existing, \.deletedAt)
                    assign(stamp, to: existing, \.updatedAt)
                    assign(Optional(stamp), to: existing, \.syncedAt)
                case .republishLocal, .keepLocalAndPush:
                    needsFollowupPush = true
                case .keepLocal:
                    break
                }
            } else {
                let list = ScratchpadList(title: title, order: dto.order ?? 0, ownerId: remoteOwner)
                list.id = dto.id
                list.createdAt = SyncTimestamp.parse(dto.created_at) ?? Date()
                list.deletedAt = SyncTimestamp.parse(dto.deleted_at)
                list.updatedAt = remoteStamp ?? Date()
                list.syncedAt = remoteStamp
                context.insert(list)
                localById[dto.id] = list
                if remoteStamp == nil { needsFollowupPush = true }
            }
        }

        // Once a complete RLS-filtered snapshot no longer contains a shared list,
        // access has been revoked. Remove its cached content immediately so a former
        // collaborator cannot continue reading it offline.
        let revokedListIds = Set(localById.compactMap { id, list in
            !remoteIds.contains(id) && list.ownerId != nil && list.ownerId != uid ? id : nil
        })
        if !revokedListIds.isEmpty {
            for item in (try? context.fetch(FetchDescriptor<ScratchpadItem>())) ?? [] where revokedListIds.contains(item.listId) {
                context.delete(item)
            }
            for id in revokedListIds {
                if let list = localById.removeValue(forKey: id) { context.delete(list) }
            }
        }
        missingScratchpadListIds = pruneVanished(
            localById.filter { !remoteIds.contains($0.key) && !needsPush($0.value) },
            previouslyMissing: missingScratchpadListIds,
            context: context
        )
        return needsFollowupPush
    }
    
    private func mergeRemoteScratchpadItems(_ dtos: [SupabaseScratchpadItemDTO],
                                            authorizedListIds: Set<String>,
                                            context: ModelContext, uid: String) -> Bool {
        var needsFollowupPush = false
        guard let all = try? context.fetch(FetchDescriptor<ScratchpadItem>()) else { return false }
        var localById = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var remoteIds = Set<String>()
        
        for dto in dtos {
            guard dto.user_id?.isEmpty == false,
                  let remoteListId = dto.list_id,
                  authorizedListIds.contains(remoteListId) else { continue }
            remoteIds.insert(dto.id)
            let text = (dto.text ?? "").trimmingCharacters(in: .whitespaces)
            let remoteStamp = SyncTimestamp.parse(dto.updated_at).map { clock.toLocal($0) }
            
            if let existing = localById[dto.id] {
                switch MergePolicy.resolve(remoteUpdatedAt: remoteStamp, localUpdatedAt: existing.updatedAt, localSyncedAt: existing.syncedAt) {
                case .adoptRemote(let stamp):
                    assign(remoteListId, to: existing, \.listId)
                    assign(text, to: existing, \.text)
                    assign(dto.completed ?? existing.completed, to: existing, \.completed)
                    assign(dto.order ?? existing.order, to: existing, \.order)
                    assign(SyncTimestamp.parse(dto.created_at) ?? existing.createdAt, to: existing, \.createdAt)
                    assign(SyncTimestamp.parse(dto.deleted_at), to: existing, \.deletedAt)
                    assign(SyncTimestamp.parse(dto.completed_at), to: existing, \.completedAt)
                    assign(stamp, to: existing, \.updatedAt)
                    assign(Optional(stamp), to: existing, \.syncedAt)
                case .republishLocal, .keepLocalAndPush:
                    needsFollowupPush = true
                case .keepLocal:
                    break
                }
            } else {
                let item = ScratchpadItem(listId: remoteListId, text: text, order: dto.order ?? 0)
                item.id = dto.id
                item.completed = dto.completed ?? false
                item.createdAt = SyncTimestamp.parse(dto.created_at) ?? Date()
                item.deletedAt = SyncTimestamp.parse(dto.deleted_at)
                item.completedAt = SyncTimestamp.parse(dto.completed_at)
                item.updatedAt = remoteStamp ?? Date()
                item.syncedAt = remoteStamp
                context.insert(item)
                localById[dto.id] = item
                if remoteStamp == nil { needsFollowupPush = true }
            }
        }
        missingScratchpadItemIds = pruneVanished(
            localById.filter { !remoteIds.contains($0.key) && !needsPush($0.value) },
            previouslyMissing: missingScratchpadItemIds,
            context: context
        )
        return needsFollowupPush
    }
    
    /// A row that was in sync and has disappeared from a complete server snapshot was
    /// hard-deleted on another device. Deleting it locally is deferred until it has been
    /// absent from two consecutive snapshots.
    private func pruneVanished<T: PersistentModel>(_ candidates: [String: T], previouslyMissing: Set<String>, context: ModelContext) -> Set<String> {
        var stillMissing = Set<String>()
        for (id, model) in candidates {
            if previouslyMissing.contains(id) {
                context.delete(model)
            } else {
                stillMissing.insert(id)
            }
        }
        return stillMissing
    }
    
    // MARK: - Local Store Helpers
    
    /// SwiftData does not enforce uniqueness on `id`, so duplicates are collapsed by keeping
    /// the most recently edited row. This also keeps the merge from trapping on duplicate keys.
    private func deduplicatedTasks(context: ModelContext) -> [String: TaskItem] {
        let all = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        var byId: [String: TaskItem] = [:]
        for task in all {
            guard let existing = byId[task.id] else {
                byId[task.id] = task
                continue
            }
            if task.updatedAt > existing.updatedAt {
                context.delete(existing)
                byId[task.id] = task
            } else {
                context.delete(task)
            }
        }
        return byId
    }
    
    private func deduplicatedHabits(context: ModelContext) -> [String: HabitItem] {
        let all = (try? context.fetch(FetchDescriptor<HabitItem>())) ?? []
        var byId: [String: HabitItem] = [:]
        for habit in all {
            guard let existing = byId[habit.id] else {
                byId[habit.id] = habit
                continue
            }
            if habit.updatedAt > existing.updatedAt {
                context.delete(existing)
                byId[habit.id] = habit
            } else {
                context.delete(habit)
            }
        }
        return byId
    }
    
    @discardableResult
    func purgeLocalStore(context: ModelContext) -> Bool {
        // Establish a committed recovery point before staging destructive deletes.
        // If either save fails, no half-purged cache may remain visible in memory.
        guard persist(context) else { return false }
        guard let tasks = try? context.fetch(FetchDescriptor<TaskItem>()),
              let habits = try? context.fetch(FetchDescriptor<HabitItem>()),
              let items = try? context.fetch(FetchDescriptor<ScratchpadItem>()),
              let lists = try? context.fetch(FetchDescriptor<ScratchpadList>()) else {
            lastError = "Local data could not be read, so it was not cleared."
            return false
        }
        for task in tasks { context.delete(task) }
        for habit in habits { context.delete(habit) }
        for item in items { context.delete(item) }
        for list in lists { context.delete(list) }
        guard persist(context) else {
            context.rollback()
            // SwiftData can leave rolled-back deletions detached from the context.
            // Re-register the same objects so the recovery copy remains visible and
            // pending for a later save even when storage is temporarily unavailable.
            for task in tasks { context.insert(task) }
            for habit in habits { context.insert(habit) }
            for list in lists { context.insert(list) }
            for item in items { context.insert(item) }
            return false
        }
        return true
    }

    @discardableResult
    private func persist(_ context: ModelContext) -> Bool {
        guard context.hasChanges else { return true }
        let succeeded = testingPersistenceSave?(context)
            ?? PersistenceSafety.save(context, operation: "Saving synchronized data")
        if !succeeded { lastError = "Local save failed. Changes remain pending for retry." }
        return succeeded
    }
    
    private func needsPush(_ task: TaskItem) -> Bool {
        MergePolicy.needsPush(updatedAt: task.updatedAt, syncedAt: task.syncedAt)
    }
    
    private func needsPush(_ habit: HabitItem) -> Bool {
        MergePolicy.needsPush(updatedAt: habit.updatedAt, syncedAt: habit.syncedAt)
    }
    
    @discardableResult
    private func assign<Root: AnyObject, Value: Equatable>(_ value: Value, to root: Root, _ keyPath: ReferenceWritableKeyPath<Root, Value>) -> Bool {
        guard root[keyPath: keyPath] != value else { return false }
        root[keyPath: keyPath] = value
        return true
    }
    
    // MARK: - Tombstones
    
    private func persistLedger() {
        guard persistsLedger else { return }
        UserDefaults.standard.set(ledger.encoded(), forKey: StoreKey.tombstones)
    }
    
    @discardableResult
    private func flushTombstones() async -> Bool {
        var succeeded = true
        for table in SyncTable.all {
            let pending = ledger.unconfirmedIds(table: table)
            guard !pending.isEmpty else { continue }
            for chunk in pending.chunked(into: deleteBatchSize) {
                if await deleteRows(table: table, ids: chunk) {
                    ledger.confirm(table: table, ids: chunk)
                } else {
                    succeeded = false
                    break
                }
            }
        }
        ledger.pruneConfirmed()
        persistLedger()
        return succeeded
    }
    
    // MARK: - HTTP Helpers (with auto-refresh on 401)
    
    /// Update only the version we reconciled. A concurrent change or deletion
    /// leaves an empty result, so the local edit stays dirty for another pull.
    private func writeTasks(_ payload: [[String: Any]], replacing remote: SupabaseTaskDTO? = nil) async -> Set<String>? {
        guard !payload.isEmpty else { return [] }
        guard var components = URLComponents(string: "\(supabaseURL)/rest/v1/\(SyncTable.tasks)") else { return nil }
        if let remote {
            components.queryItems = [
                URLQueryItem(name: "id", value: "eq.\(remote.id)"),
                URLQueryItem(name: "updated_at", value: remote.updated_at.map { "eq.\($0)" } ?? "is.null"),
                URLQueryItem(name: "completed", value: remote.completed.map { "eq.\($0)" } ?? "is.null"),
                URLQueryItem(name: "deleted_at", value: remote.deleted_at.map { "eq.\($0)" } ?? "is.null"),
                URLQueryItem(name: "select", value: "id")
            ]
        } else {
            components.queryItems = [URLQueryItem(name: "on_conflict", value: "id"), URLQueryItem(name: "select", value: "id")]
        }
        // PostgREST interprets a literal plus in query values as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = remote == nil ? "POST" : "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(remote == nil ? "resolution=ignore-duplicates,return=representation" : "return=representation",
                         forHTTPHeaderField: "Prefer")
        let body: Any = remote == nil ? payload : payload[0]
        guard let encoded = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        request.httpBody = encoded
        guard let (data, response) = await authenticatedRequest(request) else { return nil }

        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            let error = String(decoding: data, as: UTF8.self)
            if tasksSupportHabitId, Self.mentionsMissingHabitIdColumn(error) {
                tasksSupportHabitId = false
                return await writeTasks(payload.map { $0.filter { $0.key != "habit_id" } }, replacing: remote)
            }
            if tasksSupportIntervalEnteredAt, Self.mentionsMissingIntervalEnteredAtColumn(error) {
                tasksSupportIntervalEnteredAt = false
                return await writeTasks(payload.map { $0.filter { $0.key != "interval_entered_at" } }, replacing: remote)
            }
        }

        guard validate(response: response, data: data, action: "Write tasks") else { return nil }
        #if DEBUG
        // Older scripted transports use an empty body to acknowledge successful inserts.
        if !persistsSessionTokens, remote == nil, data.isEmpty {
            return Set(payload.compactMap { $0["id"] as? String })
        }
        #endif
        struct AcceptedTask: Decodable { let id: String }
        guard let rows = try? JSONDecoder().decode([AcceptedTask].self, from: data) else { return nil }
        return Set(rows.map(\.id))
    }

    private func upsert(table: String, payload: [[String: Any]]) async -> Bool {
        guard !payload.isEmpty else { return true }
        guard var components = URLComponents(string: "\(supabaseURL)/rest/v1/\(table)") else { return false }
        components.queryItems = [URLQueryItem(name: "on_conflict", value: "id")]
        guard let url = components.url else { return false }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        } catch {
            print("[Supabase] Serialization error for \(table): \(error)")
            lastError = "Serialization error: \(error.localizedDescription)"
            return false
        }
        
        guard let (data, response) = await authenticatedRequest(request) else { return false }
        
        if let httpResp = response as? HTTPURLResponse, httpResp.statusCode >= 400 {
            let body = String(data: data, encoding: .utf8) ?? ""
            if table == SyncTable.habits, habitsSupportCompletionHistory,
               Self.mentionsMissingCompletionHistoryColumn(body) {
                print("[Supabase] habits.completion_history is missing; habit statistics remain device-local. Add supabase/add_habit_completion_history.sql to sync history.")
                habitsSupportCompletionHistory = false
                let stripped = payload.map { row in row.filter { $0.key != "completion_history" } }
                return await upsert(table: table, payload: stripped)
            }
            if table == SyncTable.habits, habitsSupportPostponedDate,
               Self.mentionsMissingPostponedDateColumn(body) {
                print("[Supabase] habits.postponed_date is missing; postponement remains device-local. Add supabase/add_habit_postponed_date.sql to sync it.")
                habitsSupportPostponedDate = false
                let stripped = payload.map { row in row.filter { $0.key != "postponed_date" } }
                return await upsert(table: table, payload: stripped)
            }
        }
        
        return validate(response: response, data: data, action: "Upsert \(table)")
    }
    
    /// Recognises PostgREST's schema-cache and Postgres' undefined-column errors.
    static func mentionsMissingHabitIdColumn(_ body: String) -> Bool {
        let lowered = body.lowercased()
        guard lowered.contains("habit_id") else { return false }
        return lowered.contains("pgrst204")
            || lowered.contains("42703")
            || lowered.contains("could not find")
            || lowered.contains("does not exist")
    }

    static func mentionsMissingIntervalEnteredAtColumn(_ body: String) -> Bool {
        let lowered = body.lowercased()
        guard lowered.contains("interval_entered_at") else { return false }
        return lowered.contains("pgrst204")
            || lowered.contains("42703")
            || lowered.contains("could not find")
            || lowered.contains("does not exist")
    }

    static func mentionsMissingCompletionHistoryColumn(_ body: String) -> Bool {
        let lowered = body.lowercased()
        guard lowered.contains("completion_history") else { return false }
        return lowered.contains("pgrst204")
            || lowered.contains("42703")
            || lowered.contains("could not find")
            || lowered.contains("does not exist")
    }

    static func mentionsMissingPostponedDateColumn(_ body: String) -> Bool {
        let lowered = body.lowercased()
        guard lowered.contains("postponed_date") else { return false }
        return lowered.contains("pgrst204") || lowered.contains("42703") || lowered.contains("could not find") || lowered.contains("does not exist")
    }
    
    private func deleteRows(table: String, ids: [String]) async -> Bool {
        guard let uid = userId else { return false }
        guard var components = URLComponents(string: "\(supabaseURL)/rest/v1/\(table)") else { return false }
        components.queryItems = [
            URLQueryItem(name: "id", value: "in.(\(ids.joined(separator: ",")))"),
            URLQueryItem(name: "user_id", value: "eq.\(uid)")
        ]
        guard let url = components.url else { return false }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        
        guard let (data, response) = await authenticatedRequest(request) else { return false }
        return validate(response: response, data: data, action: "Delete \(table)")
    }
    
    /// Reads a whole table in pages. Returns `nil` unless the full snapshot was retrieved.
    private func fetchAll<T: Decodable & SupabaseRowDTO>(table: String, uid: String, filterByUserId: Bool = true) async -> [T]? {
        var results: [T] = []
        var offset = 0
        var seenIds = Set<String>()
        
        for _ in 0..<maxPages {
            guard var components = URLComponents(string: "\(supabaseURL)/rest/v1/\(table)") else { return nil }
            var queryItems = [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "order", value: "id.asc"),
                URLQueryItem(name: "limit", value: "\(pageSize)"),
                URLQueryItem(name: "offset", value: "\(offset)")
            ]
            if filterByUserId {
                queryItems.insert(URLQueryItem(name: "user_id", value: "eq.\(uid)"), at: 1)
            }
            components.queryItems = queryItems
            guard let url = components.url else { return nil }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.cachePolicy = .reloadIgnoringLocalCacheData
            
            guard let (data, response) = await authenticatedRequest(request),
                  validate(response: response, data: data, action: "Fetch \(table)") else { return nil }
            
            let rows: [FailableRow<T>]
            do {
                rows = try JSONDecoder().decode([FailableRow<T>].self, from: data)
            } catch {
                print("[Supabase] Decode \(table) error: \(error)")
                lastError = "Decode \(table) error: \(error.localizedDescription)"
                return nil
            }
            
            let decoded = rows.compactMap { $0.value }
            guard decoded.count == rows.count else {
                let unreadableCount = rows.count - decoded.count
                print("[Supabase] Rejected incomplete \(table) snapshot with \(unreadableCount) unreadable row(s)")
                lastError = "Incomplete \(table) snapshot: \(unreadableCount) unreadable row(s)"
                return nil
            }
            let pageIds = Set(decoded.map(\.id))
            guard pageIds.count == decoded.count, seenIds.isDisjoint(with: pageIds) else {
                lastError = "Incomplete \(table) snapshot: pagination repeated rows"
                return nil
            }
            seenIds.formUnion(pageIds)
            results.append(contentsOf: decoded)
            
            // A short page is the last page.
            if rows.count < pageSize { return results }
            offset += pageSize
        }
        lastError = "Incomplete \(table) snapshot: pagination limit reached"
        return nil
    }
    
    private func validate(response: URLResponse, data: Data, action: String) -> Bool {
        guard let httpResp = response as? HTTPURLResponse else { return false }
        if httpResp.statusCode >= 400 {
            let body = String(data: data, encoding: .utf8) ?? ""
            if Self.mentionsMissingTable(body) {
                print("[Supabase] \(action) table missing on remote server; operating locally.")
                return false
            }
            let msg = "\(action) error (HTTP \(httpResp.statusCode)): \(body)"
            print("[Supabase] \(msg)")
            lastError = msg
            return false
        }
        lastError = nil
        return true
    }
    
    static func mentionsMissingTable(_ body: String) -> Bool {
        let lowered = body.lowercased()
        return lowered.contains("pgrst205")
            || lowered.contains("42p01")
            || lowered.contains("could not find the table")
            || lowered.contains("does not exist")
    }
    
    /// Sends a request with auth headers. Retries once on 401 after refreshing the session.
    private func authenticatedRequest(_ request: URLRequest, allowRetry: Bool = true) async -> (Data, URLResponse)? {
        var req = request
        req.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
        
        let sentAt = Date()
        do {
            let (data, response) = try await transport.data(for: req)
            updateServerClock(from: response, sentAt: sentAt)
            
            if let httpResp = response as? HTTPURLResponse, httpResp.statusCode == 401, allowRetry {
                if await refreshAccessToken() {
                    return await authenticatedRequest(request, allowRetry: false)
                }
                return nil
            }
            
            return (data, response)
        } catch {
            if let urlErr = error as? URLError, urlErr.code == .cancelled {
                return nil
            }
            print("[Supabase] Request error: \(error)")
            lastError = "Network error: \(error.localizedDescription)"
            return nil
        }
    }
    
    private func updateServerClock(from response: URLResponse, sentAt: Date) {
        guard let httpResp = response as? HTTPURLResponse,
              let serverDate = ServerClock.parseHTTPDate(httpResp.value(forHTTPHeaderField: "Date")) else { return }
        if clock.adopt(serverDate: serverDate, sentAt: sentAt, receivedAt: Date()) {
            UserDefaults.standard.set(clock.offset, forKey: StoreKey.serverTimeOffset)
        }
    }
    
    private func noteSyncSuccess() {
        backoff.recordSuccess()
        lastSyncedAt = Date()
    }
    
    // MARK: - List Collaborator Management
    
    func fetchMembers(for listId: String) async -> [ScratchpadMemberDTO] {
        guard isAuthenticated, let _ = userId else { return [] }
        await ensureFreshToken()
        
        guard var components = URLComponents(string: "\(supabaseURL)/rest/v1/\(SyncTable.scratchpadListMembers)") else { return [] }
        components.queryItems = [
            URLQueryItem(name: "select", value: "*"),
            URLQueryItem(name: "list_id", value: "eq.\(listId)"),
            URLQueryItem(name: "order", value: "created_at.asc")
        ]
        guard let url = components.url else { return [] }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        
        guard let (data, response) = await authenticatedRequest(request),
              validate(response: response, data: data, action: "Fetch members") else { return [] }
        
        do {
            return try JSONDecoder().decode([ScratchpadMemberDTO].self, from: data)
        } catch {
            print("[Supabase] Decode members error: \(error)")
            return []
        }
    }
    
    func inviteCollaborator(listId: String, email: String) async -> (success: Bool, error: String?) {
        guard isAuthenticated, let uid = userId else { return (false, "Not authenticated") }
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmedEmail.isEmpty, trimmedEmail.contains("@") else {
            return (false, "Invalid email address".localized)
        }
        await ensureFreshToken()
        
        guard let url = URL(string: "\(supabaseURL)/rest/v1/\(SyncTable.scratchpadListMembers)") else {
            return (false, "Invalid URL")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var payload: [String: Any] = [
            "list_id": listId,
            "owner_id": uid,
            "invited_email": trimmedEmail,
            "role": "editor"
        ]
        if let email = userEmail, !email.isEmpty {
            payload["owner_email"] = email
        }
        
        func createRequest(with bodyDict: [String: Any]) -> URLRequest? {
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("return=minimal", forHTTPHeaderField: "Prefer")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(withJSONObject: bodyDict)
            return req
        }
        
        guard let request = createRequest(with: payload) else {
            return (false, "Serialization error")
        }
        
        guard var (data, response) = await authenticatedRequest(request) else {
            return (false, "Network error")
        }
        
        if let httpResp = response as? HTTPURLResponse, httpResp.statusCode >= 400 {
            let body = String(data: data, encoding: .utf8) ?? ""
            if body.contains("owner_email") {
                // If owner_email column is not yet present on remote DB, retry without it
                var fallbackPayload = payload
                fallbackPayload.removeValue(forKey: "owner_email")
                if let fallbackReq = createRequest(with: fallbackPayload),
                   let (retryData, retryResp) = await authenticatedRequest(fallbackReq) {
                    data = retryData
                    response = retryResp
                }
            }
        }
        
        if let httpResp = response as? HTTPURLResponse, httpResp.statusCode >= 400 {
            let body = String(data: data, encoding: .utf8) ?? ""
            if body.contains("duplicate") || body.contains("unique") || body.contains("23505") {
                return (false, "User already invited")
            }
            return (false, "Error (HTTP \(httpResp.statusCode)): \(body)")
        }
        
        return (true, nil)
    }
    
    func removeCollaborator(memberId: String) async -> Bool {
        guard isAuthenticated else { return false }
        await ensureFreshToken()
        
        guard let url = URL(string: "\(supabaseURL)/rest/v1/\(SyncTable.scratchpadListMembers)?id=eq.\(memberId)") else {
            return false
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        
        guard let (data, response) = await authenticatedRequest(request) else { return false }
        return validate(response: response, data: data, action: "Remove member")
    }
    
    func leaveSharedList(listId: String) async -> Bool {
        guard isAuthenticated, let uid = userId else { return false }
        await ensureFreshToken()
        
        let email = (userEmail ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard var components = URLComponents(string: "\(supabaseURL)/rest/v1/\(SyncTable.scratchpadListMembers)") else {
            return false
        }
        
        var queryItems = [URLQueryItem(name: "list_id", value: "eq.\(listId)")]
        if !email.isEmpty {
            queryItems.append(URLQueryItem(name: "or", value: "(member_user_id.eq.\(uid),invited_email.ilike.\(email))"))
        } else {
            queryItems.append(URLQueryItem(name: "member_user_id", value: "eq.\(uid)"))
        }
        components.queryItems = queryItems
        
        guard let url = components.url else { return false }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        
        guard let (data, response) = await authenticatedRequest(request) else { return false }
        return validate(response: response, data: data, action: "Leave list")
    }
}

// MARK: - Test Seams

#if DEBUG
/// Lets the tests drive the real merge, payload and tombstone code against an in-memory
/// store. Nothing here performs any networking, and none of it is compiled into a release
/// build.
extension SupabaseSyncManager {
    static func makeForTesting(context: ModelContext,
                               uid: String = "test-user",
                               transport: HTTPDataTransport? = nil) -> SupabaseSyncManager {
        let manager = SupabaseSyncManager(loadStoredSession: false, transport: transport)
        manager.persistsLedger = false
        manager.persistsSessionTokens = false
        manager.ledger = TombstoneLedger()
        manager.modelContext = context
        manager.userId = uid
        manager.accessToken = "test-access-token"
        manager.refreshToken = "test-refresh-token"
        manager.accessTokenExpiry = Date.distantFuture
        manager.isAuthenticated = transport != nil
        return manager
    }

    func testingPush() async -> Bool { await pushToSupabase() }
    func testingRunSyncCycle() async -> Bool { await runSyncCycle(force: true) }
    func testingRunSyncCycle(expectedSession: UUID) async -> Bool {
        await runSyncCycle(force: true, expectedSession: expectedSession)
    }
    var testingSessionIdentifier: UUID { sessionGeneration }
    func testingInvalidateScheduledSyncWork() { invalidateScheduledSyncWork() }

    func testingFetchTasks() async -> [SupabaseTaskDTO]? {
        guard let uid = userId else { return nil }
        return await fetchAll(table: SyncTable.tasks, uid: uid)
    }

    func testingDeleteAccount() async -> Bool { await deleteAccount() }
    func testingPurgeLocalStore() -> Bool {
        guard let context = modelContext else { return false }
        return purgeLocalStore(context: context)
    }
    var testingIsAuthenticated: Bool { isAuthenticated }
    func testingSetSyncActivity(pushing: Bool, pulling: Bool) {
        isPushing = pushing
        isPulling = pulling
    }
    @discardableResult
    func testingApplyAuthResponse(_ response: AuthResponse, email: String) -> Bool {
        handleAuthSuccess(response, email: email)
    }
    
    var testingClockOffset: TimeInterval {
        get { clock.offset }
        set { clock.offset = newValue }
    }
    
    var testingLedger: TombstoneLedger {
        get { ledger }
        set { ledger = newValue }
    }
    
    var testingSupportsHabitIdColumn: Bool {
        get { tasksSupportHabitId }
        set { tasksSupportHabitId = newValue }
    }

    var testingSupportsHabitCompletionHistoryColumn: Bool {
        get { habitsSupportCompletionHistory }
        set { habitsSupportCompletionHistory = newValue }
    }

    var testingSupportsHabitPostponedDateColumn: Bool {
        get { habitsSupportPostponedDate }
        set { habitsSupportPostponedDate = newValue }
    }
    
    var testingUserId: String? { userId }
    
    /// Applies a complete server snapshot. Returns whether a follow-up push is needed.
    @discardableResult
    func testingMerge(tasks: [SupabaseTaskDTO] = [], habits: [SupabaseHabitDTO] = []) -> Bool {
        guard let context = modelContext, let uid = userId else { return false }
        var needsFollowup = mergeRemoteTasks(tasks, context: context, uid: uid)
        if mergeRemoteHabits(habits, context: context, uid: uid) { needsFollowup = true }
        let localTasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let localHabits = (try? context.fetch(FetchDescriptor<HabitItem>())) ?? []
        if HabitTaskLink.recoverGeneratedLinks(tasks: localTasks, habits: localHabits) { needsFollowup = true }
        if DataIntegrityRepair.repairDuplicateHourHabitTasks(localTasks) { needsFollowup = true }
        if HabitTaskLink.reconcileCompletion(tasks: localTasks, habits: localHabits) { needsFollowup = true }
        return persist(context) ? needsFollowup : false
    }

    @discardableResult
    func testingMergeScratchpads(lists: [SupabaseScratchpadListDTO], items: [SupabaseScratchpadItemDTO]) -> Bool {
        guard let context = modelContext, let uid = userId else { return false }
        var needsFollowup = mergeRemoteScratchpadLists(lists, context: context, uid: uid)
        let authorizedListIds = Set(lists.compactMap { $0.user_id == nil ? nil : $0.id })
        if mergeRemoteScratchpadItems(items, authorizedListIds: authorizedListIds, context: context, uid: uid) { needsFollowup = true }
        return persist(context) ? needsFollowup : false
    }
    
    /// The rows a push would send, after local housekeeping.
    func testingPushableTasks() -> [TaskItem] {
        guard let context = modelContext else { return [] }
        return pushableTasks(context: context).filter { needsPush($0) }
    }
    
    func testingPushableHabits() -> [HabitItem] {
        guard let context = modelContext else { return [] }
        return pushableHabits(context: context).filter { needsPush($0) }
    }
    
    /// The exact body a push would upload for one row.
    func testingTaskPayload(_ task: TaskItem) -> [String: Any] {
        taskPayload(task, uid: userId ?? "")
    }
    
    func testingHabitPayload(_ habit: HabitItem) -> [String: Any] {
        habitPayload(habit, uid: userId ?? "")
    }
    
    func testingMarkSynced(_ task: TaskItem) {
        task.syncedAt = task.updatedAt
    }
    
    func testingMarkSynced(_ habit: HabitItem) {
        habit.syncedAt = habit.updatedAt
    }
    
    func testingNeedsPush(_ task: TaskItem) -> Bool { needsPush(task) }
    func testingNeedsPush(_ habit: HabitItem) -> Bool { needsPush(habit) }
    
    func testingSave() {
        guard let context = modelContext else { return }
        persist(context)
    }

    func testingFailPersistenceSaves() {
        testingPersistenceSave = { _ in false }
    }

    func testingPersistenceSaveResults(_ results: [Bool]) {
        var remaining = results
        testingPersistenceSave = { context in
            let result = remaining.isEmpty ? true : remaining.removeFirst()
            if result { return PersistenceSafety.save(context, operation: "Testing save") }
            return false
        }
    }
}
#endif

// MARK: - Utilities

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return isEmpty ? [] : [self] }
        return stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}
