//
//  AuthLocalTests.swift
//  mystabxTests
//

import Testing
@testable import mystabx

struct AuthLocalTests {
    @Test func seedOwnerPasswordHashMatchesHMAC() {
        let hex = PasswordHasher.hmacSHA256Hex(password: "mystabx", salt: "owner-seed-v1")
        #expect(hex == "ea2161ccbe767ea8d7b58010a8ec84af1643034bc5bafcdf1c2274575680bbbc")
    }

    @Test func localAuthAcceptsSeedOwner() async throws {
        let service = LocalAuthService()
        let token = try await service.authenticate(
            AuthCredentials(username: "owner", password: "mystabx")
        )
        #expect(token.user.username == "owner")
        #expect(!token.sessionID.isEmpty)
    }

    @Test func localAuthRejectsBadPassword() async {
        let service = LocalAuthService()
        await #expect(throws: AuthError.invalidCredentials) {
            _ = try await service.authenticate(
                AuthCredentials(username: "owner", password: "wrong")
            )
        }
    }

    @Test func remoteStubReportsNotConfigured() async {
        let stub = RemoteAuthClientStub(baseURL: nil)
        await #expect(throws: AuthError.remoteNotConfigured) {
            _ = try await stub.authenticate(
                AuthCredentials(username: "owner", password: "mystabx")
            )
        }
    }
}
