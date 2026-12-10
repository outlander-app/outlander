//
//  DirectConnectionTests.swift
//  OutlanderTests
//

import XCTest

class DirectConnectionTests: XCTestCase {
    let app = "/Applications/Outlander.app/Contents/MacOS/Outlander"

    // MARK: - #connect

    func test_connect_host_and_port() {
        let result = DirectConnection.parse(commandArguments: " localhost 8000")
        XCTAssertEqual(result, .success(DirectConnection(host: "localhost", port: 8000, key: nil)))
        XCTAssertEqual(try? result.get().sendsHandshake, false)
    }

    func test_connect_with_key() {
        let result = DirectConnection.parse(commandArguments: " 127.0.0.1 11024 abc123")
        XCTAssertEqual(result, .success(DirectConnection(host: "127.0.0.1", port: 11024, key: "abc123")))
        XCTAssertEqual(try? result.get().sendsHandshake, true)
    }

    func test_connect_ignores_extra_spaces() {
        let result = DirectConnection.parse(commandArguments: "   localhost    8000  ")
        XCTAssertEqual(result, .success(DirectConnection(host: "localhost", port: 8000, key: nil)))
    }

    func test_connect_without_arguments_shows_usage() {
        XCTAssertEqual(DirectConnection.parse(commandArguments: ""), .failure(.usage))
        XCTAssertEqual(DirectConnection.parse(commandArguments: " localhost"), .failure(.usage))
        XCTAssertEqual(DirectConnection.parse(commandArguments: " a 1 b c"), .failure(.usage))
    }

    func test_connect_rejects_bad_ports() {
        XCTAssertEqual(DirectConnection.parse(commandArguments: " localhost abc"), .failure(.invalidPort("abc")))
        XCTAssertEqual(DirectConnection.parse(commandArguments: " localhost 0"), .failure(.invalidPort("0")))
        XCTAssertEqual(DirectConnection.parse(commandArguments: " localhost 65536"), .failure(.invalidPort("65536")))
        XCTAssertEqual(DirectConnection.parse(commandArguments: " localhost -1"), .failure(.invalidPort("-1")))
    }

    func test_loopback_hosts() {
        for host in ["localhost", "LOCALHOST", "127.0.0.1", "127.1.2.3", "::1", "[::1]"] {
            XCTAssertTrue(DirectConnection(host: host, port: 8000, key: nil).isLoopback, host)
        }
        for host in ["192.168.1.5", "lich.example.com", "localhost.example.com", "10.0.0.127"] {
            XCTAssertFalse(DirectConnection(host: host, port: 8000, key: nil).isLoopback, host)
        }
    }

    // MARK: - launch arguments

    func test_launch_without_flags() {
        let options = LaunchOptions.parse([app])
        XCTAssertNil(options.connection)
        XCTAssertNil(options.profile)
        XCTAssertEqual(options.errors, [])
    }

    func test_launch_proxy_mode_with_key() {
        let options = LaunchOptions.parse([app, "--host", "localhost", "--port", "4901", "--key", "e3b0c44298fc"])
        XCTAssertEqual(options.connection, DirectConnection(host: "localhost", port: 4901, key: "e3b0c44298fc"))
        XCTAssertEqual(options.errors, [])
    }

    func test_launch_detachable_mode_without_key() {
        let options = LaunchOptions.parse([app, "--host", "localhost", "--port", "8000"])
        XCTAssertEqual(options.connection, DirectConnection(host: "localhost", port: 8000, key: nil))
    }

    func test_launch_equals_form_and_profile() {
        let options = LaunchOptions.parse([app, "--host=127.0.0.1", "--port=8000", "--profile=Mychar"])
        XCTAssertEqual(options.connection, DirectConnection(host: "127.0.0.1", port: 8000, key: nil))
        XCTAssertEqual(options.profile, "Mychar")
    }

    func test_launch_profile_only() {
        let options = LaunchOptions.parse([app, "--profile", "Mychar"])
        XCTAssertNil(options.connection)
        XCTAssertEqual(options.profile, "Mychar")
        XCTAssertEqual(options.errors, [])
    }

    func test_launch_ignores_system_arguments() {
        let options = LaunchOptions.parse([app, "-NSDocumentRevisionsDebugMode", "YES", "-psn_0_12345", "--host", "localhost", "--port", "8000"])
        XCTAssertEqual(options.connection, DirectConnection(host: "localhost", port: 8000, key: nil))
        XCTAssertEqual(options.errors, [])
    }

    func test_launch_host_without_port() {
        let options = LaunchOptions.parse([app, "--host", "localhost"])
        XCTAssertNil(options.connection)
        XCTAssertEqual(options.errors, [.missingHostOrPort])
    }

    func test_launch_key_without_host() {
        let options = LaunchOptions.parse([app, "--key", "abc"])
        XCTAssertNil(options.connection)
        XCTAssertEqual(options.errors, [.missingHostOrPort])
    }

    func test_launch_empty_key_does_not_connect_without_handshake() {
        let trailing = LaunchOptions.parse([app, "--host", "localhost", "--port", "4901", "--key"])
        XCTAssertNil(trailing.connection)
        XCTAssertEqual(trailing.errors, [.missingValue("--key")])

        let equals = LaunchOptions.parse([app, "--host", "localhost", "--port", "4901", "--key="])
        XCTAssertNil(equals.connection)
        XCTAssertEqual(equals.errors, [.invalidKey])
    }

    func test_launch_flag_followed_by_flag_is_missing_value() {
        let options = LaunchOptions.parse([app, "--host", "--port", "8000"])
        XCTAssertNil(options.connection)
        XCTAssertEqual(options.errors, [.missingValue("--host"), .missingHostOrPort])
    }

    func test_launch_bad_port() {
        let options = LaunchOptions.parse([app, "--host", "localhost", "--port", "http"])
        XCTAssertNil(options.connection)
        XCTAssertEqual(options.errors, [.invalidPort("http")])
    }

    func test_launch_key_with_whitespace_is_rejected() {
        let options = LaunchOptions.parse([app, "--host", "localhost", "--port", "4901", "--key=abc\r\nquit"])
        XCTAssertNil(options.connection)
        XCTAssertEqual(options.errors, [.invalidKey])
    }
}
