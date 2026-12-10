//
//  GameServer.swift
//  Outlander
//
//  Created by Joseph McBride on 7/19/19.
//  Copyright © 2019 Joe McBride. All rights reserved.
//

import Foundation

enum GameServerState {
    case connected
    case data(Data, String)
    case closed(Error?)
}

class GameServer {
    var socket: Socket?
    var callback: ((GameServerState) -> Void)?
    var connection: String = ""
    var matchedToken = false

    var isConnected: Bool {
        socket?.isConnected ?? false
    }

    var log = LogManager.getLog(String(describing: GameServer.self))

    init(_ callback: @escaping (GameServerState) -> Void) {
        self.callback = callback
    }

    /// - Parameters:
    ///   - key: the login key to send, followed by the frontend string.
    ///     Pass nil to send no handshake at all, for a session that is
    ///     already logged in (a headless Lich session's detachable client
    ///     port), where both lines would otherwise reach the game as typed
    ///     commands.
    ///   - announcePid: with no key, tell Lich Outlander's process id so it
    ///     can bring this window back into focus. Only meaningful when Lich
    ///     runs on this machine.
    func connect(host: String, port: UInt16, key: String?, announcePid: Bool = false) {
        if let key {
            connection = "\(key)\r\n/FE:STORMFRONT /VERSION:1.0.26 /P:OSX /XML\r\n"
            matchedToken = false
        } else {
            // Lich consumes this line itself; it is never sent to the game.
            connection = announcePid ? "SET_FRONTEND_PID \(ProcessInfo.processInfo.processIdentifier)\r\n" : ""
            // A headless session is past the login prompt, so do not wait
            // for "GSw" or answer it with a blank line.
            matchedToken = true
        }

        socket = Socket({ [weak self] state in
            switch state {
            case .connected:
                self?.callback?(.connected)
                if let connection = self?.connection, !connection.isEmpty {
                    self?.socket?.writeAndReadToNewline(connection)
                } else {
                    self?.socket?.readToNewline()
                }

            case let .data(data, str, _):
                if self?.matchedToken == false, str?.contains("GSw") == true {
                    self?.matchedToken = true

                    if let index = str!.index(of: "GSw") {
                        let substring = str![..<index]
                        self?.callback?(.data(data, String(substring)))
                    }

                    self?.socket?.write("\r\n")
                    self?.socket?.readToNewline()
                    return
                }

                self?.callback?(.data(data, str ?? ""))
                self?.socket?.readToNewline()

            case let .closed(error):
                self?.matchedToken = false
                self?.callback?(.closed(error))

            default:
                self?.log.info("game sever: \(state)")
            }
        }, queue: DispatchQueue(label: "com.outlander:GameServer\(UUID().uuidString)", qos: .userInteractive))

        socket?.connect(host: host, port: port)
    }

    func disconnect() {
        socket?.disconnect()
        matchedToken = false
    }

    func sendCommand(_ command: String) {
        guard isConnected else {
            return
        }

        socket?.write("\(command)\r\n")
    }
}
