import Darwin
import Foundation
import SshSigningWaitCore

/// Dispatches test-helper stubs when `ssh-signing-wait-tests` is invoked via a
/// symlinked stub name (no inline shell scripts needed).
func maybeRunStubMode() {
    guard let arg0 = CommandLine.arguments.first else { return }
    let name = URL(fileURLWithPath: arg0).lastPathComponent
    let args = Array(CommandLine.arguments.dropFirst())
    let env = ProcessInfo.processInfo.environment

    switch name {
    case "stub-ssh-stdin-exit42":
        let header = "ARGS:\(args.joined(separator: " "))\n"
        FileHandle.standardOutput.write(Data(header.utf8))
        let stdinData = FileHandle.standardInput.readDataToEndOfFile()
        FileHandle.standardOutput.write(stdinData)
        exit(42)

    case "stub-real-ssh":
        let line = "real-ssh:\(args.joined(separator: " "))\n"
        FileHandle.standardOutput.write(Data(line.utf8))
        exit(0)

    case "ssh" where env["TEST_REAL_SSH_STUB"] == "1":
        let line = "real-ssh:\(args.joined(separator: " "))\n"
        FileHandle.standardOutput.write(Data(line.utf8))
        exit(0)

    case "stub-ssh-concurrent":
        let checkout = env["SSH_SIGNING_WAIT_CHECKOUT"] ?? ""
        if let traceFile = env["TEST_TRACE_FILE"] {
            appendLine("start:\(checkout)", to: traceFile)
        }
        if checkout == "checkout-alpha" {
            if let readyFile = env["TEST_ALPHA_READY"] {
                FileManager.default.createFile(atPath: readyFile, contents: Data())
            }
            if let notifyLog = env["TEST_NOTIFY_LOG"] {
                for _ in 0..<100 {
                    if let content = try? String(contentsOfFile: notifyLog, encoding: .utf8),
                        content.contains("SSH · checkout-alpha, checkout-beta")
                    {
                        break
                    }
                    Thread.sleep(forTimeInterval: 0.05)
                }
            }
        }
        if let traceFile = env["TEST_TRACE_FILE"] {
            appendLine("end:\(checkout)", to: traceFile)
        }
        exit(0)

    case "stub-notify":
        if let notifyLog = env["TEST_NOTIFY_LOG"] {
            appendLine(args.joined(separator: " "), to: notifyLog)
        }
        exit(0)

    case "stub-watcher-active":
        exit(0)

    case "stub-idle-zero":
        FileHandle.standardOutput.write(Data("0\n".utf8))
        exit(0)

    case "stub-locked-no":
        exit(1)

    default:
        return
    }
}

private func appendLine(_ line: String, to path: String) {
    let data = Data("\(line)\n".utf8)
    let fd = open(path, O_WRONLY | O_CREAT | O_APPEND, 0o600)
    guard fd >= 0 else { return }
    defer { close(fd) }
    data.withUnsafeBytes { raw in
        if let base = raw.baseAddress {
            _ = write(fd, base, raw.count)
        }
    }
}

private func makeTempDir() throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("ssh-signing-wait-tests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

private func locateWrapperBinary() -> String? {
    if let explicit = ProcessInfo.processInfo.environment["SSH_SIGNING_WAIT_BIN"],
        !explicit.isEmpty,
        FileManager.default.isExecutableFile(atPath: explicit)
    {
        return explicit
    }
    if let selfBin = currentExecutablePath() {
        let sibling = URL(fileURLWithPath: selfBin)
            .deletingLastPathComponent()
            .appendingPathComponent("ssh-signing-wait")
            .path
        if FileManager.default.isExecutableFile(atPath: sibling) {
            return sibling
        }
    }
    return nil
}

func integrationTests(_ run: TestRun) {
    run.test("FileCoordinator recovers stale lock and prunes dead waiter entries") {
        let tmp = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let stateDir = tmp.path

        // Seed a stale lock owned by dead PID 999999 and a dead waiter entry.
        let lockDir = "\(stateDir)/lock"
        let waitersDir = "\(stateDir)/waiters"
        try FileManager.default.createDirectory(atPath: lockDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(atPath: waitersDir, withIntermediateDirectories: true)
        try "999999\n".write(toFile: "\(lockDir)/pid", atomically: true, encoding: .utf8)
        try "dead-repo\ngithub.com\ngit@github.com\n".write(
            toFile: "\(waitersDir)/999999.entry", atomically: true, encoding: .utf8)

        var sent: [NotificationPayload] = []
        var removed: [String] = []
        let coordinator = FileCoordinator(
            stateDir: stateDir,
            notifyPrefix: "SSH",
            notifyGroup: "ssh-signing-wait",
            lockPollInterval: 0.01,
            pid: 4242,
            sleepFn: { _ in },
            sendNotification: { sent.append($0) },
            removeNotification: { removed.append($0) },
            isAlive: { $0 == 4242 }
        )

        coordinator.acquireLock()
        coordinator.registerWaiter(checkout: "live-repo", subtitle: "github.com", message: "git@github.com")
        coordinator.updateCollatedNotification()
        coordinator.cleanup()

        run.expectEqual(
            sent,
            [
                NotificationPayload(
                    title: "SSH · live-repo",
                    subtitle: "github.com",
                    message: "git@github.com",
                    group: "ssh-signing-wait"
                )
            ]
        )
        run.expectEqual(removed, ["ssh-signing-wait"])
        run.expect(!FileManager.default.fileExists(atPath: "\(waitersDir)/999999.entry"))
        run.expect(!FileManager.default.fileExists(atPath: lockDir))
    }

    guard let wrapperBin = locateWrapperBinary(), let selfBin = currentExecutablePath() else {
        return
    }

    func makeStub(_ name: String, in dir: URL) throws -> String {
        let dest = dir.appendingPathComponent(name).path
        try FileManager.default.createSymbolicLink(atPath: dest, withDestinationPath: selfBin)
        return dest
    }

    run.test("binary preserves stdin, stdout, arguments, and non-zero exit code untouched") {
        let tmp = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let stubDir = tmp.appendingPathComponent("stubs")
        try FileManager.default.createDirectory(at: stubDir, withIntermediateDirectories: true)

        let stubSsh = try makeStub("stub-ssh-stdin-exit42", in: stubDir)
        let stubNotify = try makeStub("stub-notify", in: stubDir)
        let stubWatcher = try makeStub("stub-watcher-active", in: stubDir)
        let stubIdle = try makeStub("stub-idle-zero", in: stubDir)
        let stubLocked = try makeStub("stub-locked-no", in: stubDir)
        let notifyLog = tmp.appendingPathComponent("notify.log").path

        let process = Process()
        process.executableURL = URL(fileURLWithPath: wrapperBin)
        process.arguments = ["-o", "SendEnv=GIT_PROTOCOL", "git@github.com", "git-upload-pack 'a/b.git'"]
        process.environment = [
            "PATH": ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin",
            "APPROVAL_WAIT_STATE_DIR": tmp.appendingPathComponent("state").path,
            "APPROVAL_WAIT_IDLE_CMD": stubIdle,
            "APPROVAL_WAIT_LOCKED_CMD": stubLocked,
            "APPROVAL_WAIT_WATCHER_ACTIVE_CMD": stubWatcher,
            "APPROVAL_WAIT_NOTIFY_CMD": stubNotify,
            "SSH_SIGNING_WAIT_REAL_SSH": stubSsh,
            "SSH_SIGNING_WAIT_CHECKOUT": "demo-repo",
            "TEST_NOTIFY_LOG": notifyLog,
        ]

        let stdinPipe = Pipe()
        let stdoutPipe = Pipe()
        process.standardInput = stdinPipe
        process.standardOutput = stdoutPipe
        process.standardError = FileHandle.nullDevice

        try process.run()
        stdinPipe.fileHandleForWriting.write(Data("line-one\nline-two\n".utf8))
        try stdinPipe.fileHandleForWriting.close()
        let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        run.expectEqual(process.terminationStatus, 42)
        run.expectEqual(
            String(data: stdoutData, encoding: .utf8),
            "ARGS:-o SendEnv=GIT_PROTOCOL git@github.com git-upload-pack 'a/b.git'\nline-one\nline-two\n"
        )
    }

    run.test("binary PATH shim resolves real ssh without self-recursion") {
        let tmp = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let shimDir = tmp.appendingPathComponent("shim")
        let realDir = tmp.appendingPathComponent("real")
        let stubDir = tmp.appendingPathComponent("stubs")
        try FileManager.default.createDirectory(at: shimDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: realDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: stubDir, withIntermediateDirectories: true)

        let shimSsh = shimDir.appendingPathComponent("ssh").path
        try FileManager.default.createSymbolicLink(atPath: shimSsh, withDestinationPath: wrapperBin)
        let realSsh = realDir.appendingPathComponent("ssh").path
        try FileManager.default.createSymbolicLink(atPath: realSsh, withDestinationPath: selfBin)
        // Dispatch via stub name: symlink realDir/ssh -> stubDir/stub-real-ssh? No, basename is "ssh",
        // so point directly to a tiny helper? Better: check if basename is "ssh" in maybeRunStubMode?
        // Actually, realDir/ssh is a symlink to selfBin, so argv[0] will be ".../real/ssh" whose
        // basename is "ssh"! Let's handle "ssh" in stub mode only when TEST_REAL_SSH_STUB=1!
        let stubNotify = try makeStub("stub-notify", in: stubDir)
        let stubWatcher = try makeStub("stub-watcher-active", in: stubDir)
        let stubIdle = try makeStub("stub-idle-zero", in: stubDir)
        let stubLocked = try makeStub("stub-locked-no", in: stubDir)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: shimSsh)
        process.arguments = ["git@github.com", "echo", "hi"]
        process.environment = [
            "PATH": "\(shimDir.path):\(realDir.path):/usr/bin:/bin",
            "APPROVAL_WAIT_STATE_DIR": tmp.appendingPathComponent("state").path,
            "APPROVAL_WAIT_IDLE_CMD": stubIdle,
            "APPROVAL_WAIT_LOCKED_CMD": stubLocked,
            "APPROVAL_WAIT_WATCHER_ACTIVE_CMD": stubWatcher,
            "APPROVAL_WAIT_NOTIFY_CMD": stubNotify,
            "SSH_SIGNING_WAIT_CHECKOUT": "demo-repo",
            "TEST_REAL_SSH_STUB": "1",
        ]
        let stdoutPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = FileHandle.nullDevice

        try process.run()
        let out = String(
            data: stdoutPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)
        process.waitUntilExit()

        run.expectEqual(process.terminationStatus, 0)
        run.expectEqual(out, "real-ssh:git@github.com echo hi\n")
    }

    run.test("binary collates two concurrent checkouts under one lock and names both in notification") {
        let tmp = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let stubDir = tmp.appendingPathComponent("stubs")
        try FileManager.default.createDirectory(at: stubDir, withIntermediateDirectories: true)

        let stubSsh = try makeStub("stub-ssh-concurrent", in: stubDir)
        let stubNotify = try makeStub("stub-notify", in: stubDir)
        let stubWatcher = try makeStub("stub-watcher-active", in: stubDir)
        let stubIdle = try makeStub("stub-idle-zero", in: stubDir)
        let stubLocked = try makeStub("stub-locked-no", in: stubDir)

        let stateDir = tmp.appendingPathComponent("state").path
        let traceFile = tmp.appendingPathComponent("trace.log").path
        let alphaReady = tmp.appendingPathComponent("alpha.ready").path
        let notifyLog = tmp.appendingPathComponent("notify.log").path

        func makeProcess(checkout: String, repo: String) -> Process {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: wrapperBin)
            p.arguments = ["git@github.com", "git-receive-pack", repo]
            p.environment = [
                "PATH": ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin",
                "APPROVAL_WAIT_STATE_DIR": stateDir,
                "APPROVAL_WAIT_LOCK_POLL_INTERVAL": "0.05",
                "APPROVAL_WAIT_IDLE_CMD": stubIdle,
                "APPROVAL_WAIT_LOCKED_CMD": stubLocked,
                "APPROVAL_WAIT_WATCHER_ACTIVE_CMD": stubWatcher,
                "APPROVAL_WAIT_NOTIFY_CMD": stubNotify,
                "SSH_SIGNING_WAIT_REAL_SSH": stubSsh,
                "SSH_SIGNING_WAIT_CHECKOUT": checkout,
                "TEST_TRACE_FILE": traceFile,
                "TEST_ALPHA_READY": alphaReady,
                "TEST_NOTIFY_LOG": notifyLog,
            ]
            p.standardOutput = FileHandle.nullDevice
            p.standardError = FileHandle.nullDevice
            return p
        }

        let alpha = makeProcess(checkout: "checkout-alpha", repo: "alpha.git")
        try alpha.run()

        for _ in 0..<100 {
            if FileManager.default.fileExists(atPath: alphaReady) { break }
            Thread.sleep(forTimeInterval: 0.05)
        }
        run.expect(FileManager.default.fileExists(atPath: alphaReady), "alpha should hold lock")

        let beta = makeProcess(checkout: "checkout-beta", repo: "beta.git")
        try beta.run()

        alpha.waitUntilExit()
        beta.waitUntilExit()

        run.expectEqual(alpha.terminationStatus, 0)
        run.expectEqual(beta.terminationStatus, 0)

        let trace = (try? String(contentsOfFile: traceFile, encoding: .utf8)) ?? ""
        run.expectEqual(
            trace,
            "start:checkout-alpha\nend:checkout-alpha\nstart:checkout-beta\nend:checkout-beta\n"
        )

        let notifyLines = ((try? String(contentsOfFile: notifyLog, encoding: .utf8)) ?? "")
            .split(separator: "\n")
            .map(String.init)
        run.expect(
            notifyLines.contains(
                "-title SSH · checkout-alpha, checkout-beta -subtitle github.com -message git@github.com -group ssh-signing-wait"
            ),
            "expected collated notification in \(notifyLines)"
        )
        run.expectEqual(notifyLines.last, "-remove ssh-signing-wait")
    }
}
