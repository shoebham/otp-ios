import IdentityLookup
import OSLog

private let log = Logger(subsystem: "com.shoebham.OTPIsland", category: "MessageFilter")

/// Invoked by iOS for every SMS/MMS from an **unknown sender** once the user enables
/// this app under Settings → Messages → Unknown & Spam.
final class MessageFilterHandler: ILMessageFilterExtension {}

extension MessageFilterHandler: ILMessageFilterQueryHandling {
    func handle(
        _ queryRequest: ILMessageFilterQueryRequest,
        context: ILMessageFilterExtensionContext,
        completion: @escaping (ILMessageFilterQueryResponse) -> Void
    ) {
        let response = ILMessageFilterQueryResponse()
        // Never junk OTP-bearing messages — keep them in the inbox / Transactions.
        response.action = .allow

        let body = queryRequest.messageBody ?? ""
        let sender = queryRequest.sender ?? ""

        if let result = OTPPipeline.process(
            body: body,
            sender: sender,
            source: .sms,
            presentLiveActivity: true,
            postLocalNotification: true,
            liveActivityDuration: 60
        ) {
            log.info("Captured SMS OTP \(result.otp.code, privacy: .private) from \(sender, privacy: .public)")
            // Hint Messages to file under Transactions when supported.
            if #available(iOS 16.0, *) {
                response.action = .allow
            }
        } else {
            log.debug("No OTP in message from \(sender, privacy: .public)")
        }

        completion(response)
    }
}

extension MessageFilterHandler: ILMessageFilterCapabilitiesQueryHandling {
    @available(iOS 16.0, *)
    func handle(
        _ capabilitiesQueryRequest: ILMessageFilterCapabilitiesQueryRequest,
        context: ILMessageFilterExtensionContext,
        completion: @escaping (ILMessageFilterCapabilitiesQueryResponse) -> Void
    ) {
        let response = ILMessageFilterCapabilitiesQueryResponse()
        // Declare transactional focus so OTP / bank style SMS land under Transactions.
        response.transactionalSubActions = [
            .transactionalFinance,
            .transactionalOrders,
            .transactionalReminders,
            .transactionalOthers
        ]
        response.promotionalSubActions = [
            .promotionalOffers,
            .promotionalCoupons,
            .promotionalOthers
        ]
        completion(response)
    }
}
