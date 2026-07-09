import SwiftUI

struct AccountsView: View {
    @EnvironmentObject private var store: AccountStore
    @EnvironmentObject private var liveActivity: LiveActivityManager

    @State private var showAdd = false
    @State private var tick = Date.now

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            Group {
                if store.accounts.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(store.accounts) { account in
                            AccountRow(account: account, now: tick) {
                                liveActivity.presentTOTP(account: account)
                            }
                        }
                        .onDelete { store.delete(at: $0) }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Authenticator")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
                if liveActivity.isActivityActive {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("End Island", role: .destructive) {
                            liveActivity.endActivity()
                        }
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddAccountView { account in
                    store.add(account)
                }
            }
            .onReceive(timer) { tick = $0 }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No accounts", systemImage: "lock.shield")
        } description: {
            Text("Add a TOTP account (Authenticator-style) and pin codes to the Dynamic Island.")
        } actions: {
            Button("Add account") { showAdd = true }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
        }
    }
}

private struct AccountRow: View {
    let account: OTPAccount
    let now: Date
    let onPin: () -> Void

    var body: some View {
        let generator = account.generator()
        let code = generator?.code(at: now) ?? "------"
        let remaining = generator?.remainingSeconds(at: now) ?? 0
        let period = max(account.period, 1)

        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color.orange.opacity(0.2), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: CGFloat(remaining) / CGFloat(period))
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(remaining)")
                    .font(.caption2.monospacedDigit().weight(.semibold))
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(account.displayTitle)
                    .font(.headline)
                if !account.displaySubtitle.isEmpty {
                    Text(account.displaySubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(format(code))
                    .font(.title2.monospacedDigit().weight(.bold))
                    .contentTransition(.numericText())
            }

            Spacer()

            Button(action: onPin) {
                Image(systemName: "platter.filled.top.and.arrow.up.iphone")
                    .font(.title3)
                    .foregroundStyle(.orange)
                    .padding(8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Pin to Dynamic Island")
        }
        .padding(.vertical, 4)
        .animation(.linear(duration: 0.2), value: code)
    }

    private func format(_ code: String) -> String {
        let digits = code.filter(\.isNumber)
        guard digits.count >= 6 else { return code }
        let mid = digits.count / 2
        return "\(digits.prefix(mid)) \(digits.suffix(digits.count - mid))"
    }
}

struct AddAccountView: View {
    @Environment(\.dismiss) private var dismiss

    var onSave: (OTPAccount) -> Void

    @State private var name = ""
    @State private var issuer = ""
    @State private var secret = ""
    @State private var otpauth = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("From otpauth URI") {
                    TextField("otpauth://totp/...", text: $otpauth, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .lineLimit(2...4)
                    Button("Parse URI") { parseURI() }
                }

                Section("Manual entry") {
                    TextField("Issuer (e.g. GitHub)", text: $issuer)
                    TextField("Account name", text: $name)
                    TextField("Base32 secret", text: $secret)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.body.monospaced())
                }

                if let error {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }

                Section {
                    Button("Add sample (demo secret)") {
                        // Secret "JBSWY3DPEHPK3PXP" → well-known test vector style
                        onSave(OTPAccount(
                            name: "you@example.com",
                            issuer: "Demo",
                            secretBase32: "JBSWY3DPEHPK3PXP"
                        ))
                        dismiss()
                    }
                }
            }
            .navigationTitle("Add account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveManual() }
                        .disabled(secret.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func parseURI() {
        if let account = OTPAccount.fromOTPAuthURI(otpauth) {
            onSave(account)
            dismiss()
        } else {
            error = "Could not parse otpauth URI."
        }
    }

    private func saveManual() {
        let cleaned = secret.uppercased().filter { !$0.isWhitespace && $0 != "=" }
        guard TOTPGenerator(base32Secret: cleaned) != nil else {
            error = "Secret is not valid Base32."
            return
        }
        onSave(OTPAccount(
            name: name.isEmpty ? "Account" : name,
            issuer: issuer,
            secretBase32: cleaned
        ))
        dismiss()
    }
}
