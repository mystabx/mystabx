//
//  AuthSessionController.swift
//  mystabx
//
//  App-level session: start on LoginView; enter main shell after success.
//

import Foundation
import Observation

@Observable
@MainActor
final class AuthSessionController {
    private static let sessionDefaultsKey = "mystabx.auth.session"

    private let authService: any AuthService
    private let defaults: UserDefaults

    private(set) var session: AuthSessionToken?
    var errorMessage: String = ""
    var isAuthenticating: Bool = false

    var isAuthenticated: Bool { session != nil }

    init(
        authService: any AuthService = AuthServiceFactory.make(),
        defaults: UserDefaults = .standard
    ) {
        self.authService = authService
        self.defaults = defaults
        self.session = Self.loadPersistedSession(from: defaults)
    }

    func login(username: String, password: String) async {
        errorMessage = ""
        isAuthenticating = true
        defer { isAuthenticating = false }

        do {
            let token = try await authService.authenticate(
                AuthCredentials(username: username, password: password)
            )
            session = token
            persist(token)
        } catch let error as AuthError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func logout() {
        session = nil
        defaults.removeObject(forKey: Self.sessionDefaultsKey)
        errorMessage = ""
    }

    private func persist(_ token: AuthSessionToken) {
        // Session metadata only (no password). Future: move sessionID to Keychain.
        do {
            let data = try JSONEncoder().encode(token)
            defaults.set(data, forKey: Self.sessionDefaultsKey)
        } catch {
            errorMessage = AuthError.storageFailure(error.localizedDescription).localizedDescription
        }
    }

    private static func loadPersistedSession(from defaults: UserDefaults) -> AuthSessionToken? {
        guard let data = defaults.data(forKey: sessionDefaultsKey) else { return nil }
        return try? JSONDecoder().decode(AuthSessionToken.self, from: data)
    }
}
