import AccessPulseAccessibilityKit
import XCTest

final class AccessPulseGuidanceDemoTests: XCTestCase {
    func testContextSummaryIncludesNextFieldAndAction() {
        let form = TransferFormState(
            recipient: "Ava Patel",
            accountNumber: "",
            amount: "",
            note: "",
            isAcknowledged: false
        )

        let summary = form.context.spokenSummary

        XCTAssertTrue(summary.contains("completed 1 of 5"))
        XCTAssertTrue(summary.contains("account number field"))
        XCTAssertTrue(summary.contains("Continue filling the form"))
    }

    func testWarningsAppearForShortAccountAndInvalidAmount() {
        let form = TransferFormState(
            recipient: "Jordan Lee",
            accountNumber: "1234",
            amount: "abc",
            note: "Utilities",
            isAcknowledged: false
        )

        XCTAssertEqual(form.warnings.count, 2)
    }

    func testCompletedFormCanSubmit() {
        let form = TransferFormState(
            recipient: "Mina Chen",
            accountNumber: "12345678",
            amount: "250.00",
            note: "Consulting invoice",
            isAcknowledged: true
        )

        XCTAssertTrue(form.canSubmit)
        XCTAssertNil(form.nextIncompleteField)
    }

    func testGuidancePlannerReturnsReadyStepForCompleteForm() {
        let form = TransferFormState(
            recipient: "Mina Chen",
            accountNumber: "12345678",
            amount: "250.00",
            note: "Consulting invoice",
            isAcknowledged: true
        )

        let step = GuidancePlanner.nextStep(for: form)

        XCTAssertEqual(step.urgency, .ready)
        XCTAssertTrue(step.instruction.contains("review"))
    }

    func testLaunchConfigurationReadsUITestOverrides() {
        let processInfo = ProcessInfoStub(environment: [
            "ACCESSPULSE_RECIPIENT": "Jordan Lee",
            "ACCESSPULSE_ACCOUNT": "99887766",
            "ACCESSPULSE_AMOUNT": "500.25",
            "ACCESSPULSE_NOTE": "Rent",
            "ACCESSPULSE_ACKNOWLEDGED": "1",
            "ACCESSPULSE_VOICE": "0",
            "ACCESSPULSE_HAPTICS": "0"
        ])

        let configuration = DemoLaunchConfiguration.current(processInfo: processInfo)

        XCTAssertEqual(configuration.recipient, "Jordan Lee")
        XCTAssertEqual(configuration.accountNumber, "99887766")
        XCTAssertEqual(configuration.amount, "500.25")
        XCTAssertEqual(configuration.note, "Rent")
        XCTAssertTrue(configuration.isAcknowledged)
        XCTAssertFalse(configuration.voiceGuidanceEnabled)
        XCTAssertFalse(configuration.hapticsEnabled)
    }
}

private struct ProcessInfoStub: EnvironmentReading {
    let environment: [String: String]
}
