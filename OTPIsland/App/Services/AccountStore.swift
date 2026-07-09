import Foundation
import SwiftUI

/// Persists TOTP accounts in the Keychain-backed app container via UserDefaults + JSON.
/// Secrets stay on-device only.
@MainActor
final class AccountStore: ObservableObject {
    @Published private(set) var accounts: [OTPAccount] = []

    private let key = "otp.accounts.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func load() {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([OTPAccount].self, from: data)
        else {
            accounts = []
            return
        }
        accounts = decoded.sorted { $0.createdAt > $1.createdAt }
    }

    func add(_ account: OTPAccount) {
        accounts.insert(account, at: 0)
        save()
    }

    func delete(at offsets: IndexSet) {
        accounts.remove(atOffsets: offsets)
        save()
    }

    func delete(_ account: OTPAccount) {
        accounts.removeAll { $0.id == account.id }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(accounts) {
            defaults.set(data, forKey: key)
        }
    }
}
