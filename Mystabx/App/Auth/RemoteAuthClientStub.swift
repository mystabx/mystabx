//
//  RemoteAuthClientStub.swift
//  mystabx
//
//  Remote user verification stub.
//
//  Planned contract (not implemented this phase):
//  - Transport: HTTPS / TLS only.
//  - POST /auth/login may carry { username, password } only over TLS,
//    or preferably { username, challengeId, passwordProof } after
//    GET /auth/challenge?username=… returns salt/nonce (never echo password).
//  - Storage on server: Argon2id (or equivalent) password hash; refresh token hash only.
//  - Client must not write plaintext passwords to disk; session tokens go to Keychain.
//

import Foundation

struct RemoteAuthClientStub: AuthService {
    /// Placeholder base URL for future wiring (Info.plist / config).
    var baseURL: URL? = nil

    func authenticate(_ credentials: AuthCredentials) async throws -> AuthSessionToken {
        _ = credentials
        guard baseURL != nil else {
            throw AuthError.remoteNotConfigured
        }
        // Intentionally unimplemented: no real network call in this phase.
        throw AuthError.remoteUnavailable("RemoteAuthClientStub — wire TLS client later")
    }
}
