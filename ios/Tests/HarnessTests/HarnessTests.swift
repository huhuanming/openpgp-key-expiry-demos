import Foundation
import XCTest
@testable import Harness

final class HarnessTests: XCTestCase {
    func testProbe() throws {
        let thisFile = URL(fileURLWithPath: #filePath)
        let packageRoot = thisFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let repoRoot = packageRoot.deletingLastPathComponent()
        let fixtureDir = repoRoot.appendingPathComponent("fixtures", isDirectory: true)

        let publicKey = try String(
            contentsOf: fixtureDir.appendingPathComponent("public_key.asc"),
            encoding: .utf8
        )
        let cleartextSignature = try String(
            contentsOf: fixtureDir.appendingPathComponent("signed_before_expiry.asc"),
            encoding: .utf8
        )

        let result = try VerificationProbe.run(
            publicKeyArmored: publicKey,
            cleartextSignature: cleartextSignature
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(result)
        if let json = String(data: data, encoding: .utf8) {
            print("PROBE_RESULT_BEGIN")
            print(json)
            print("PROBE_RESULT_END")
        }

        XCTAssertTrue(result.keyExpiredNow)
        XCTAssertTrue(result.verifyPassed)
    }
}
