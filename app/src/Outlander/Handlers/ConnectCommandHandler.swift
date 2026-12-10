//
//  ConnectCommandHandler.swift
//  Outlander
//

import Foundation

struct DirectConnectEvent: Event {
    var connection: DirectConnection
}

/// `#connect <host> <port> [key]`
///
/// Connects straight to a game host or Lich, skipping the eaccess login.
/// Leave out the key to attach to a headless Lich session's detachable
/// client port (Lich detachable mode).
class ConnectCommandHandler: ICommandHandler {
    var command = "#connect"

    func handle(_ command: String, with context: GameContext) {
        let arguments = String(command.dropFirst(self.command.count))

        switch DirectConnection.parse(commandArguments: arguments) {
        case let .success(connection):
            context.events2.post(DirectConnectEvent(connection: connection))
        case let .failure(error):
            context.events2.echoError(error.message)
        }
    }
}
