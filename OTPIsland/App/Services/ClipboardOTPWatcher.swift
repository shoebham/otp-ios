import Foundation
import UIKit

/// Optionally watches the pasteboard for freshly copied SMS / OTP text.
@MainActor
final class ClipboardOTPWatcher: ObservableObject {
    @Published var lastDetected: OTPExtractor.ExtractionResult?
    @Published var lastRawText: String = ""

    private let extractor = OTPExtractor()
    private var lastChangeCount = UIPasteboard.general.changeCount

    func checkPasteboard() {
        let board = UIPasteboard.general
        guard board.changeCount != lastChangeCount else { return }
        lastChangeCount = board.changeCount
        guard let text = board.string, !text.isEmpty else { return }
        // Avoid huge pastes
        guard text.count < 2000 else { return }
        lastRawText = text
        lastDetected = extractor.extract(from: text)
    }
}
