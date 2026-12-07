//
//  AuthService.swift
//  mystabx
//
//  Auth protocol layer: local now, remote later (TLS + no plaintext password at rest).
//

import Foundation

/// User verification contract shared by local and remote implementations.
///
/// ## Evolution (remote)
/// 1. Fetch user record / salt / challenge over **TLS**.
/// 2. Verify with hash / HMAC / Argon2id — **never** store or log plaintext passwords.
/// 3. Optionally accept `AuthCredentials.passwordProof` + `clientChallenge` instead of raw password.
/// 4. Return short-lived access token + refresh (refresh hash only at rest).
protocol AuthService: Sendable {
    /// Verify credentials and return a session token on success.
    func authenticate(_ credentials: AuthCredentials) async throws -> AuthSessionToken
}

/// Factory for the active verifier. Local is default; remote is a stub until configured.
enum AuthServiceFactory: Sendable {
    enum Backend: String, Sendable {
        case local
        case remote
    }

    /// Switch later via preference / Info.plist without rewriting call sites.
    nonisolated static var activeBackend: Backend { .local }

    nonisolated static func make() -> any AuthService {
        switch activeBackend {
        case .local:
            return LocalAuthService()
        case .remote:
            return RemoteAuthClientStub()
        }
    }
}
