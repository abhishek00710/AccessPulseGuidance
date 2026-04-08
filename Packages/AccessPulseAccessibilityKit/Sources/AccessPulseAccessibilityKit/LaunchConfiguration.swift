import Foundation

public protocol EnvironmentReading {
    var environment: [String: String] { get }
}

extension ProcessInfo: EnvironmentReading {}

public struct DemoLaunchConfiguration: Equatable, Sendable {
    public let recipient: String
    public let accountNumber: String
    public let amount: String
    public let note: String
    public let isAcknowledged: Bool
    public let voiceGuidanceEnabled: Bool
    public let hapticsEnabled: Bool
    public let demoSceneText: [String]
    public let demoPeopleCount: Int?

    public init(
        recipient: String,
        accountNumber: String,
        amount: String,
        note: String,
        isAcknowledged: Bool,
        voiceGuidanceEnabled: Bool,
        hapticsEnabled: Bool,
        demoSceneText: [String],
        demoPeopleCount: Int?
    ) {
        self.recipient = recipient
        self.accountNumber = accountNumber
        self.amount = amount
        self.note = note
        self.isAcknowledged = isAcknowledged
        self.voiceGuidanceEnabled = voiceGuidanceEnabled
        self.hapticsEnabled = hapticsEnabled
        self.demoSceneText = demoSceneText
        self.demoPeopleCount = demoPeopleCount
    }

    public var usesDemoSurroundings: Bool {
        !demoSceneText.isEmpty || demoPeopleCount != nil
    }

    public static func current(processInfo: EnvironmentReading = ProcessInfo.processInfo) -> DemoLaunchConfiguration {
        let environment = processInfo.environment

        return DemoLaunchConfiguration(
            recipient: environment["ACCESSPULSE_RECIPIENT"] ?? "Ava Patel",
            accountNumber: environment["ACCESSPULSE_ACCOUNT"] ?? "",
            amount: environment["ACCESSPULSE_AMOUNT"] ?? "",
            note: environment["ACCESSPULSE_NOTE"] ?? "",
            isAcknowledged: environment["ACCESSPULSE_ACKNOWLEDGED"] == "1",
            voiceGuidanceEnabled: environment["ACCESSPULSE_VOICE"] != "0",
            hapticsEnabled: environment["ACCESSPULSE_HAPTICS"] != "0",
            demoSceneText: environment["ACCESSPULSE_SCENE_TEXT"]?
                .split(separator: "|")
                .map { String($0) } ?? [],
            demoPeopleCount: environment["ACCESSPULSE_PEOPLE"].flatMap(Int.init)
        )
    }
}
