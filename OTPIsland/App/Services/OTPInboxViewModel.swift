import Foundation
import SwiftUI

@MainActor
final class OTPInboxViewModel: ObservableObject {
    @Published private(set) var history: [CapturedOTP] = []
    @Published private(set) var latest: CapturedOTP?

    private var timer: Timer?
    private var lastSeenID: UUID?
    private var cfObserverRegistered = false

    func start() {
        NotificationBridge.requestAuthorization()
        reload()

        // Poll App Group — Message Filter writes here when SMS arrives.
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.reload() }
        }

        if !cfObserverRegistered {
            cfObserverRegistered = true
            let callback: CFNotificationCallback = { _, observer, _, _, _ in
                guard let observer else { return }
                let box = Unmanaged<OTPInboxViewModel>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    box.reload(presentIfNew: true)
                }
            }
            CFNotificationCenterAddObserver(
                CFNotificationCenterGetDarwinNotifyCenter(),
                Unmanaged.passUnretained(self).toOpaque(),
                callback,
                AppGroup.darwinNotificationName,
                nil,
                .deliverImmediately
            )
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func reload(presentIfNew: Bool = false) {
        let store = OTPStore.shared
        history = store.loadHistory()
        let newLatest = store.latest()
        if presentIfNew, let newLatest, newLatest.id != lastSeenID {
            LiveActivityBridge.present(otp: newLatest, duration: 60)
        }
        if let newLatest {
            lastSeenID = newLatest.id
        }
        latest = newLatest
    }

    func pin(_ otp: CapturedOTP) {
        LiveActivityBridge.present(otp: otp, duration: 60)
    }

    func endLiveActivity() {
        LiveActivityBridge.endAll()
    }

    func clear() {
        OTPStore.shared.clearHistory()
        lastSeenID = nil
        reload()
    }

    /// Exercises the same pipeline as a real SMS (no Messages API required).
    func simulateSMS(_ body: String, sender: String = "DemoBank") {
        OTPPipeline.process(
            body: body,
            sender: sender,
            source: .sms,
            presentLiveActivity: true,
            postLocalNotification: true,
            liveActivityDuration: 60
        )
        reload()
    }
}
