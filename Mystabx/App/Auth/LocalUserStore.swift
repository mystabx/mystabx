//
//  LocalUserStore.swift
//  mystabx
//
//  Seed + optional Application Support JSON of local users (password hashes only).
//

import Foundation

struct LocalUserRecord: Codable, Equatable, Sendable {
    var id: String
    var username: String
    var displayName: String
    var status: String
    /// Per-user salt (not secret alone).
    var passwordSalt: String
    /// HMAC-SHA256 hex; never store plaintext password.
    var passwordHash: String
    /// Reserved for remote challenge/hash exchange.
    var challengeAlgorithm: String?
}

/// Reads bundled seed users and merges optional `~/Library/Application Support/mystabx/local-users.json`.
struct LocalUserStore: Sendable {
    /// Demo seed (same persona as historical Vue mock: `owner` / `mystabx`).
    /// Hash = HMAC-SHA256(pepper=`mystabx.local.v1`, msg=`owner-seed-v1` || `mystabx`).
    static let seedUsers: [LocalUserRecord] = [
        LocalUserRecord(
            id: "u-owner",
            username: "owner",
            displayName: "Owner",
            status: "active",
            passwordSalt: "owner-seed-v1",
            passwordHash: "ea2161ccbe767ea8d7b58010a8ec84af1643034bc5bafcdf1c2274575680bbbc",
            challengeAlgorithm: "hmac-sha256"
        )
    ]

    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func loadUsers() throws -> [LocalUserRecord] {
        var byUsername: [String: LocalUserRecord] = Dictionary(
            uniqueKeysWithValues: Self.seedUsers.map { ($0.username.lowercased(), $0) }
        )

        if let overrideURL = try? applicationSupportUsersURL(),
           fileManager.fileExists(atPath: overrideURL.path) {
            let data = try Data(contentsOf: overrideURL)
            let decoded = try JSONDecoder().decode([LocalUserRecord].self, from: data)
            for record in decoded {
                guard record.passwordHash.count == 64,
                      record.passwordHash.allSatisfy(\.isHexDigit) else {
                    throw AuthError.storageFailure(
                        "local-users.json 须为 64 位 hex 密码哈希，禁止明文"
                    )
                }
                byUsername[record.username.lowercased()] = record
            }
        }

        return Array(byUsername.values)
    }

    func findActiveUser(username: String) throws -> LocalUserRecord? {
        let trimmed = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return try loadUsers().first {
            $0.username.caseInsensitiveCompare(trimmed) == .orderedSame
        }
    }

    /// `~/Library/Application Support/mystabx/local-users.json`
    func applicationSupportUsersURL() throws -> URL {
        let root = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = root.appendingPathComponent("mystabx", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("local-users.json", isDirectory: false)
    }
}
