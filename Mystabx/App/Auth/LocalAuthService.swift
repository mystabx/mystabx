//
//  LocalAuthService.swift
//  mystabx
//
//  Local credential check against hashed seed / Application Support users.
//

import Foundation

struct LocalAuthService: AuthService {
    private let store: LocalUserStore

    init(store: LocalUserStore = LocalUserStore()) {
        self.store = store
    }

    func authenticate(_ credentials: AuthCredentials) async throws -> AuthSessionToken {
        let username = credentials.username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !username.isEmpty, !credentials.password.isEmpty else {
            throw AuthError.invalidCredentials
        }

        guard let record = try store.findActiveUser(username: username) else {
            throw AuthError.invalidCredentials
        }

        guard record.status.lowercased() == "active" else {
            throw AuthError.inactiveUser
        }

        let expected = record.passwordHash.lowercased()
        let actual: String
        if let proof = credentials.passwordProof, !proof.isEmpty {
            // Future remote/local challenge path: client already computed the proof.
            actual = proof.lowercased()
        } else {
            actual = PasswordHasher.hmacSHA256Hex(
                password: credentials.password,
                salt: record.passwordSalt
            )
        }

        guard PasswordHasher.secureEquals(actual, expected) else {
            throw AuthError.invalidCredentials
        }

        let user = AuthenticatedUser(
            id: record.id,
            username: record.username,
            displayName: record.displayName
        )
        return AuthSessionToken(
            user: user,
            sessionID: UUID().uuidString,
            issuedAt: Date()
        )
    }
}
