//
//  AuthModels.swift
//  mystabx
//
//  Shared auth request / result types for local and remote verifiers.
//

import Foundation

/// Authenticated principal after a successful credential check.
struct AuthenticatedUser: Equatable, Codable, Sendable {
    var id: String
    var username: String
    var displayName: String
}

/// Login credentials presented by the UI.
///
/// - Important: Never log `password` or persist it in plaintext.
/// - Remote path (future): prefer sending `passwordProof` / challenge response over TLS
///   instead of raw password whenever the server supports a challenge/hash exchange.
struct AuthCredentials: Sendable {
    var username: String
    var password: String
    /// Reserved: client-side hash / HMAC proof for challenge-response (remote).
    var passwordProof: String? = nil
    /// Reserved: server-issued challenge id or nonce (remote).
    var clientChallenge: String? = nil
}

enum AuthError: LocalizedError, Equatable {
    case invalidCredentials
    case inactiveUser
    case remoteNotConfigured
    case remoteUnavailable(String)
    case storageFailure(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "用户名或密码错误"
        case .inactiveUser:
            return "账号已停用"
        case .remoteNotConfigured:
            return "远程鉴权尚未配置"
        case .remoteUnavailable(let detail):
            return "远程鉴权不可用：\(detail)"
        case .storageFailure(let detail):
            return "本地用户存储失败：\(detail)"
        }
    }
}

/// Outcome of a successful authenticate call.
struct AuthSessionToken: Equatable, Codable, Sendable {
    var user: AuthenticatedUser
    /// Opaque local session marker (not a JWT yet). Remote will replace with access/refresh.
    var sessionID: String
    var issuedAt: Date
}
