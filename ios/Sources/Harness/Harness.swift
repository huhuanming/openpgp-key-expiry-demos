import Foundation
import Gopenpgp

public struct VerificationProbeResult: Codable {
    public let engine: String
    public let fixture: String
    public let nowUnix: Int64
    public let keyExpiredNow: Bool
    public let verifyPassed: Bool
    public let error: String?
    public let signatureCreationTime: Int64
    public let signedByKeyIdHex: String?
}

public enum VerificationProbe {
    public static func run(publicKeyArmored: String, cleartextSignature: String) throws -> VerificationProbeResult {
        guard let publicKey = CryptoKey(fromArmored: publicKeyArmored) else {
            throw NSError(domain: "VerificationProbe", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse public key"])
        }

        guard let pgp = CryptoPGP() else {
            throw NSError(domain: "VerificationProbe", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create PGP handle"])
        }

        guard let verifyBuilder = pgp.verify(),
              let builderWithKey = verifyBuilder.verificationKey(publicKey),
              let verifyHandle = try? builderWithKey.new() else {
            throw NSError(domain: "VerificationProbe", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed to create verify handle"])
        }

        guard let signatureData = cleartextSignature.data(using: .utf8) else {
            throw NSError(domain: "VerificationProbe", code: 4, userInfo: [NSLocalizedDescriptionKey: "Failed to encode signature"])
        }

        let result = try verifyHandle.verifyCleartext(signatureData)
        let nowUnix = Int64(Date().timeIntervalSince1970)

        let verifyPassed: Bool
        let errorMessage: String?
        do {
            try result.signatureError()
            verifyPassed = true
            errorMessage = nil
        } catch {
            verifyPassed = false
            errorMessage = error.localizedDescription
        }

        return VerificationProbeResult(
            engine: "ios-gopenpgp",
            fixture: "signed_before_expiry.asc",
            nowUnix: nowUnix,
            keyExpiredNow: publicKey.isExpired(nowUnix),
            verifyPassed: verifyPassed,
            error: errorMessage,
            signatureCreationTime: result.signatureCreationTime(),
            signedByKeyIdHex: result.signedByKeyIdHex()
        )
    }
}
