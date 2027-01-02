import CoreGraphics
import Darwin
import Foundation
import IOKit

/// Real macOS environment backed by IOKit, CoreGraphics, Darwin libproc,
/// `FileCoordinator`, and optional test/hook command overrides.
public final class SystemApprovalEnvironment: ApprovalEnvironment {
    private let config: SshSigningWaitConfig
    private let pathEnv: String
    private lazy var coordinator = FileCoordinator(
        stateDir: config.stateDir,
        notifyPrefix: config.notifyPrefix,
        notifyGroup: config.notifyGroup,
        lockPollInterval: config.lockPollInterval,
        sleepFn: { [weak self] seconds in self?.sleep(seconds: seconds) },
        sendNotification: { [weak self] payload in self?.notifySend(payload) },
        removeNotification: { [weak self] group in self?.notifyRemove(group: group) }
    )

    public init(config: SshSigningWaitConfig, pathEnv: String) {
        self.config = config
        self.pathEnv = pathEnv
    }

    public func cleanup() {
        coordinator.cleanup()
    }

    public func now() -> Int {
        if let cmd = config.nowCmd {
            let output = runHelperCaptureStdout(cmd, arguments: []).output
            let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
            if let value = Int(trimmed) {
                return value
            }
        }
        return Int(Date().timeIntervalSince1970)
    }

    public func sleep(seconds: Double) {
        guard seconds > 0 else { return }
        if let cmd = config.sleepCmd {
            let arg =
                seconds.rounded() == seconds
                ? String(Int(seconds))
                : String(seconds)
            _ = runHelperCaptureStdout(cmd, arguments: [arg])
            return
        }
        Thread.sleep(forTimeInterval: seconds)
    }

    public func idleSeconds() -> Int {
        if let cmd = config.idleCmd {
            let output = runHelperCaptureStdout(cmd, arguments: []).output
            let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
            return Int(trimmed) ?? 0
        }
        return nativeIdleSeconds()
    }

    public func isScreenLocked() -> Bool {
        if let cmd = config.lockedCmd {
            return runHelperCaptureStdout(cmd, arguments: []).exitCode == 0
        }
        return nativeIsScreenLocked()
    }

    public func isDialogWatcherActive() -> Bool {
        if let cmd = config.watcherActiveCmd {
            return runHelperCaptureStdout(cmd, arguments: []).exitCode == 0
        }
        return nativeIsDialogWatcherActive()
    }

    public func playPromptSound(path: String) {
        if let cmd = config.soundCmd {
            _ = runHelperCaptureStdout(cmd, arguments: [path])
            return
        }
        let afplay = "/usr/bin/afplay"
        guard FileManager.default.isExecutableFile(atPath: afplay) else { return }

        var sound = path
        if !FileManager.default.fileExists(atPath: sound),
            FileManager.default.fileExists(atPath: "/System/Library/Sounds/Ping.aiff")
        {
            sound = "/System/Library/Sounds/Ping.aiff"
        }
        guard FileManager.default.fileExists(atPath: sound) else { return }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: afplay)
        process.arguments = [sound]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
    }

    public func acquireLock() {
        coordinator.acquireLock()
    }

    public func releaseLock() {
        coordinator.releaseLock()
    }

    public func shouldRefreshCollationOnJoin() -> Bool {
        coordinator.shouldRefreshCollationOnJoin()
    }

    public func registerWaiter(checkout: String, subtitle: String, message: String) {
        coordinator.registerWaiter(checkout: checkout, subtitle: subtitle, message: message)
    }

    public func unregisterWaiter() {
        coordinator.unregisterWaiter()
    }

    public func updateCollatedNotification() {
        coordinator.updateCollatedNotification()
    }

    public func runCommand(_ executable: String, arguments: [String]) -> CommandResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardInput = FileHandle.standardInput
        process.standardOutput = FileHandle.standardOutput

        let stderrPipe = Pipe()
        process.standardError = stderrPipe

        let stderrLock = NSLock()
        var captured = Data()
        let readGroup = DispatchGroup()
        readGroup.enter()

        DispatchQueue.global(qos: .userInitiated).async {
            let reader = stderrPipe.fileHandleForReading
            while true {
                let chunk = reader.availableData
                if chunk.isEmpty { break }
                FileHandle.standardError.write(chunk)
                stderrLock.lock()
                captured.append(chunk)
                stderrLock.unlock()
            }
            readGroup.leave()
        }

        do {
            try process.run()
        } catch {
            try? stderrPipe.fileHandleForWriting.close()
            readGroup.wait()
            let msg = "ssh-signing-wait: failed to run \(executable): \(error.localizedDescription)\n"
            FileHandle.standardError.write(Data(msg.utf8))
            return CommandResult(exitCode: 126, stderr: msg)
        }

        try? stderrPipe.fileHandleForWriting.close()
        process.waitUntilExit()
        readGroup.wait()

        let stderrString = String(data: captured, encoding: .utf8) ?? ""
        return CommandResult(exitCode: process.terminationStatus, stderr: stderrString)
    }

    // MARK: Notifications

    private func notifySend(_ payload: NotificationPayload) {
        let args = [
            "-title", payload.title,
            "-subtitle", payload.subtitle,
            "-message", payload.message,
            "-group", payload.group,
        ]
        if let cmd = config.notifyCmd {
            _ = runHelperCaptureStdout(cmd, arguments: args)
            return
        }
        if let notifier = findExecutable(named: "terminal-notifier", onPath: pathEnv) {
            _ = runHelperCaptureStdout(notifier, arguments: args)
            return
        }
        let osascript = "/usr/bin/osascript"
        if FileManager.default.isExecutableFile(atPath: osascript) {
            let msg = escapeAppleScript(payload.message)
            let title = escapeAppleScript(payload.title)
            let subtitle = escapeAppleScript(payload.subtitle)
            let script =
                "display notification \"\(msg)\" with title \"\(title)\" subtitle \"\(subtitle)\""
            _ = runHelperCaptureStdout(osascript, arguments: ["-e", script])
        }
    }

    private func notifyRemove(group: String) {
        let args = ["-remove", group]
        if let cmd = config.notifyCmd {
            _ = runHelperCaptureStdout(cmd, arguments: args)
            return
        }
        if let notifier = findExecutable(named: "terminal-notifier", onPath: pathEnv) {
            _ = runHelperCaptureStdout(notifier, arguments: args)
        }
    }

    // MARK: Native macOS probes

    private func nativeIdleSeconds() -> Int {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != 0 else { return 0 }
        defer { IOObjectRelease(service) }

        guard
            let prop = IORegistryEntryCreateCFProperty(
                service, "HIDIdleTime" as CFString, kCFAllocatorDefault, 0
            )?.takeRetainedValue()
        else {
            return 0
        }

        if let number = prop as? NSNumber {
            return Int(number.uint64Value / 1_000_000_000)
        }
        if let data = prop as? Data, data.count == MemoryLayout<UInt64>.size {
            let nanos = data.withUnsafeBytes { $0.load(as: UInt64.self) }
            return Int(nanos / 1_000_000_000)
        }
        return 0
    }

    private func nativeIsScreenLocked() -> Bool {
        guard let dict = CGSessionCopyCurrentDictionary() as? [String: Any] else {
            return false
        }
        if let locked = dict["CGSSessionScreenIsLocked"] as? Bool {
            return locked
        }
        if let number = dict["CGSSessionScreenIsLocked"] as? NSNumber {
            return number.boolValue
        }
        return false
    }

    private func nativeIsDialogWatcherActive() -> Bool {
        let estimatedBytes = proc_listallpids(nil, 0)
        guard estimatedBytes > 0 else { return false }
        var pids = [pid_t](repeating: 0, count: Int(estimatedBytes) * 2)
        let bufferBytes = Int32(pids.count * MemoryLayout<pid_t>.stride)
        let actualBytes = proc_listallpids(&pids, bufferBytes)
        guard actualBytes > 0 else { return false }

        let count = Int(actualBytes) / MemoryLayout<pid_t>.stride
        var pathBuffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        for index in 0..<count {
            let pid = pids[index]
            guard pid > 0 else { continue }
            let length = proc_pidpath(pid, &pathBuffer, UInt32(pathBuffer.count))
            if length > 0 {
                let path = String(cString: pathBuffer)
                if URL(fileURLWithPath: path).lastPathComponent == "onepassword-dialog-watcher" {
                    return true
                }
            }
        }
        return false
    }

    // MARK: Helpers

    private func runHelperCaptureStdout(_ executable: String, arguments: [String]) -> (
        exitCode: Int32, output: String
    ) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        let stdoutPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return (127, "")
        }
        let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(data: data, encoding: .utf8) ?? "")
    }

    private func findExecutable(named name: String, onPath path: String) -> String? {
        path.split(separator: ":")
            .map { "\($0)/\(name)" }
            .first { isRegularExecutableFile($0) }
    }

    private func escapeAppleScript(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}

public func isRegularExecutableFile(_ path: String) -> Bool {
    var isDir: ObjCBool = false
    guard FileManager.default.fileExists(atPath: path, isDirectory: &isDir), !isDir.boolValue
    else {
        return false
    }
    return FileManager.default.isExecutableFile(atPath: path)
}

public func canonicalizePath(_ path: String) -> String {
    if let resolved = realpath(path, nil) {
        defer { free(resolved) }
        return String(cString: resolved)
    }
    return URL(fileURLWithPath: path).standardizedFileURL.path
}

public func currentExecutablePath() -> String? {
    var pathBuffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
    let length = proc_pidpath(getpid(), &pathBuffer, UInt32(pathBuffer.count))
    guard length > 0 else { return nil }
    return String(cString: pathBuffer)
}
