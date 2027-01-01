// Minimal test runner matching Tests/onepassword-dialog-watcher-tests/TestRun.swift:
// nixpkgs' swiftpm has no XCTest runner on macOS, so the suite is a plain executable.

final class TestRun {
    private(set) var failed: [String] = []
    private var currentFailures: [String] = []

    func test(_ name: String, _ body: () throws -> Void) {
        currentFailures = []
        do {
            try body()
        } catch {
            currentFailures.append("threw \(error)")
        }
        if currentFailures.isEmpty {
            print("ok - \(name)")
        } else {
            print("not ok - \(name)")
            for failure in currentFailures { print("    \(failure)") }
            failed.append(name)
        }
    }

    func expect(_ condition: Bool, _ message: String = "", file: StaticString = #fileID, line: UInt = #line) {
        if !condition {
            let suffix = message.isEmpty ? "" : ": \(message)"
            currentFailures.append("\(file):\(line): expectation failed\(suffix)")
        }
    }

    func expectEqual<T: Equatable>(
        _ actual: T, _ expected: T, file: StaticString = #fileID, line: UInt = #line
    ) {
        if actual != expected {
            currentFailures.append(
                "\(file):\(line): got \(String(reflecting: actual)),"
                    + " expected \(String(reflecting: expected))")
        }
    }
}
