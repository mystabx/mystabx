//
//  PasswordHasher.swift
//  mystabx
//
//  Local password verification material: HMAC-SHA256 (no plaintext at rest).
//

import CryptoKit
import Foundation

enum PasswordHasher {
    /// App-local pepper (not a user secret). Remote should use server-side KDF (Argon2id).
    static let localPepper = "mystabx.local.v1"

    /// HMAC-SHA256(pepper, salt || utf8(password)) → lowercase hex.
    static func hmacSHA256Hex(password: String, salt: String, pepper: String = localPepper) -> String {
        let key = SymmetricKey(data: Data(pepper.utf8))
        var message = Data(salt.utf8)
        message.append(Data(password.utf8))
        let mac = HMAC<SHA256>.authenticationCode(for: message, using: key)
        return mac.map { String(format: "%02x", $0) }.joined()
    }

    /// Constant-time hex compare to reduce timing leaks on local checks.
    static func secureEquals(_ lhs: String, _ rhs: String) -> Bool {
        guard lhs.count == rhs.count else { return false }
        let a = Array(lhs.utf8)
        let b = Array(rhs.utf8)
        var diff: UInt8 = 0
        for i in 0..<a.count {
            diff |= a[i] ^ b[i]
        }
        return diff == 0
    }
}
