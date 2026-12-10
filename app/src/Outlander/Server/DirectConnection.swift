//
//  DirectConnection.swift
//  Outlander
//

import Foundation

/// A game connection that skips the eaccess login server and connects
/// straight to a host and port, such as Lich.
///
/// With a `key`, Outlander sends the usual login handshake (the key, then
/// its frontend string). That is what Lich expects in proxy mode, when it
/// logs in and launches Outlander with its custom launch command
/// `--host localhost --port %port% --key %key%`.
///
/// Without a `key`, Outlander sends no handshake. That is what Lich
/// expects in detachable mode, when it runs headless
/// (`--without-frontend --detachable-client=PORT`): the session is
/// already logged in, and the detachable client port forwards every line
/// it receives to the game.
struct DirectConnection: Equatable {
    var host: String
    var port: UInt16
    var key: String?

    var sendsHandshake: Bool {
        key != nil
    }

    var address: String {
        "\(host):\(port)"
    }

    /// Whether the host is this machine, so a process id sent to it
    /// names Outlander and not some other process on a remote host.
    var isLoopback: Bool {
        let name = host.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        return name == "localhost" || name == "::1" || name.hasPrefix("127.")
    }

    /// Validates raw host, port and key values.
    ///
    /// The host and key are written to the socket or used to open it, so
    /// neither may contain whitespace or line breaks.
    static func make(host: String, port: String, key: String?) -> Result<DirectConnection, DirectConnectionError> {
        let host = host.trimmingCharacters(in: .whitespaces)

        guard !host.isEmpty, !host.containsWhitespaceOrNewline else {
            return .failure(.invalidHost(host))
        }

        guard let portNumber = UInt16(port.trimmingCharacters(in: .whitespaces)), portNumber > 0 else {
            return .failure(.invalidPort(port))
        }

        if let key {
            guard !key.isEmpty, !key.containsWhitespaceOrNewline else {
                return .failure(.invalidKey)
            }
        }

        return .success(DirectConnection(host: host, port: portNumber, key: key))
    }

    /// Parses the arguments of `#connect <host> <port> [key]`.
    static func parse(commandArguments: String) -> Result<DirectConnection, DirectConnectionError> {
        let parts = commandArguments
            .split(whereSeparator: { $0 == " " || $0 == "\t" })
            .map(String.init)

        guard parts.count == 2 || parts.count == 3 else {
            return .failure(.usage)
        }

        return make(host: parts[0], port: parts[1], key: parts.count == 3 ? parts[2] : nil)
    }
}

enum DirectConnectionError: Error, Equatable {
    case usage
    case invalidHost(String)
    case invalidPort(String)
    case invalidKey
    case missingValue(String)
    case missingHostOrPort

    var message: String {
        switch self {
        case .usage:
            return "usage: #connect <host> <port> [key]"
        case let .invalidHost(host):
            return "invalid host '\(host)'"
        case let .invalidPort(port):
            return "invalid port '\(port)', expected a number from 1 to 65535"
        case .invalidKey:
            return "invalid key, it may not be empty or contain spaces"
        case let .missingValue(flag):
            return "\(flag) needs a value"
        case .missingHostOrPort:
            return "--host and --port must be given together (--key is optional)"
        }
    }
}

/// Options read from the command line Outlander was launched with:
///
///     Outlander --host <host> --port <port> [--key <key>] [--profile <name>]
///
/// Each flag also accepts the `--flag=value` form. Unknown arguments are
/// ignored, since macOS and Xcode add their own (`-NSDocumentRevisionsDebugMode`, `-psn_...`).
struct LaunchOptions: Equatable {
    var connection: DirectConnection?
    var profile: String?
    var errors: [DirectConnectionError] = []

    static let flags: Set<String> = ["--host", "--port", "--key", "--profile"]

    /// - Parameter arguments: the full argument list, including the
    ///   executable path at index 0 (as in `CommandLine.arguments`).
    static func parse(_ arguments: [String]) -> LaunchOptions {
        var values: [String: String] = [:]
        var options = LaunchOptions()

        var index = 1
        while index < arguments.count {
            let argument = arguments[index]
            index += 1

            let parts = argument.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            let flag = parts[0].lowercased()

            guard flags.contains(flag) else {
                continue
            }

            if parts.count == 2 {
                values[flag] = parts[1]
            } else if index < arguments.count, !arguments[index].hasPrefix("--") {
                values[flag] = arguments[index]
                index += 1
            } else {
                options.errors.append(.missingValue(flag))
            }
        }

        if let profile = values["--profile"], !profile.isEmpty {
            options.profile = profile
        }

        let host = values["--host"]
        let port = values["--port"]

        if host == nil, port == nil, values["--key"] == nil {
            return options
        }

        guard let host, let port else {
            options.errors.append(.missingHostOrPort)
            return options
        }

        // A flag that lost its value (say, an empty --key) must not turn into
        // a connection without a handshake.
        guard options.errors.isEmpty else {
            return options
        }

        switch DirectConnection.make(host: host, port: port, key: values["--key"]) {
        case let .success(connection):
            options.connection = connection
        case let .failure(error):
            options.errors.append(error)
        }

        return options
    }
}

private extension String {
    var containsWhitespaceOrNewline: Bool {
        rangeOfCharacter(from: .whitespacesAndNewlines) != nil
    }
}
