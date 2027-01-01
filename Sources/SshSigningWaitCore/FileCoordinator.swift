import Darwin
import Foundation

public func isProcessAlive(_ pid: Int32) -> Bool {
    guard pid > 0 else { return false }
    if kill(pid, 0) == 0 {
        return true
    }
    return errno == EPERM
}

/// Manages the machine-wide lock directory, waiter entries, and collated
/// notification state under `stateDir`.
public final class FileCoordinator {
    public let stateDir: String
    public let notifyPrefix: String
    public let notifyGroup: String
    public let lockPollInterval: Double
    public let pid: Int32

    private let sleepFn: (Double) -> Void
    private let sendNotification: (NotificationPayload) -> Void
    private let removeNotification: (String) -> Void
    private let isAlive: (Int32) -> Bool

    private var lockHeld = false
    private var waiterRegistered = false

    public init(
        stateDir: String,
        notifyPrefix: String,
        notifyGroup: String,
        lockPollInterval: Double,
        pid: Int32 = getpid(),
        sleepFn: @escaping (Double) -> Void = { Thread.sleep(forTimeInterval: $0) },
        sendNotification: @escaping (NotificationPayload) -> Void,
        removeNotification: @escaping (String) -> Void,
        isAlive: @escaping (Int32) -> Bool = isProcessAlive
    ) {
        self.stateDir = stateDir
        self.notifyPrefix = notifyPrefix
        self.notifyGroup = notifyGroup
        self.lockPollInterval = lockPollInterval
        self.pid = pid
        self.sleepFn = sleepFn
        self.sendNotification = sendNotification
        self.removeNotification = removeNotification
        self.isAlive = isAlive
    }

    private var lockDir: String { "\(stateDir)/lock" }
    private var lockPidFile: String { "\(lockDir)/pid" }
    private var notifyLockDir: String { "\(stateDir)/notify.lock" }
    private var waitersDir: String { "\(stateDir)/waiters" }
    private var waiterEntryFile: String { "\(waitersDir)/\(pid).entry" }
    private var lastNotificationFile: String { "\(stateDir)/last-notification" }

    public func shouldRefreshCollationOnJoin() -> Bool {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        let lockExists = fm.fileExists(atPath: lockDir, isDirectory: &isDir) && isDir.boolValue
        return lockExists && fm.fileExists(atPath: lastNotificationFile)
    }

    public func acquireLock() {
        ensureDirectory(stateDir)
        while true {
            if mkdir(lockDir, 0o700) == 0 {
                try? "\(pid)\n".write(
                    toFile: lockPidFile, atomically: false, encoding: .utf8)
                lockHeld = true
                return
            }
            if let content = try? String(contentsOfFile: lockPidFile, encoding: .utf8) {
                let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
                if let holderPid = Int32(trimmed), !isAlive(holderPid) {
                    unlink(lockPidFile)
                    rmdir(lockDir)
                    continue
                }
            }
            sleepFn(lockPollInterval)
        }
    }

    public func releaseLock() {
        guard lockHeld else { return }
        unlink(lockPidFile)
        rmdir(lockDir)
        lockHeld = false
    }

    public func registerWaiter(checkout: String, subtitle: String, message: String) {
        ensureDirectory(waitersDir)
        let tmpPath = "\(waitersDir)/.tmp.\(pid)"
        let content = "\(checkout)\n\(subtitle)\n\(message)\n"
        try? content.write(toFile: tmpPath, atomically: false, encoding: .utf8)
        rename(tmpPath, waiterEntryFile)
        waiterRegistered = true
    }

    public func unregisterWaiter() {
        guard waiterRegistered else { return }
        unlink(waiterEntryFile)
        waiterRegistered = false
        updateCollatedNotification()
    }

    public func updateCollatedNotification() {
        acquireNotifyLock()
        defer { releaseNotifyLock() }

        let entries = readLiveWaiters()
        let prevKey: String?
        if let raw = try? String(contentsOfFile: lastNotificationFile, encoding: .utf8) {
            prevKey = raw.trimmingCharacters(in: .newlines)
        } else {
            prevKey = nil
        }

        let (decision, nextKey) = collateNotification(
            waiters: entries,
            prefix: notifyPrefix,
            group: notifyGroup,
            lastPayloadKey: prevKey
        )

        switch decision {
        case .send(let payload):
            if let nextKey {
                try? "\(nextKey)\n".write(
                    toFile: lastNotificationFile, atomically: true, encoding: .utf8)
            }
            sendNotification(payload)
        case .remove(let group):
            unlink(lastNotificationFile)
            removeNotification(group)
        case .none:
            break
        }
    }

    public func cleanup() {
        releaseLock()
        unregisterWaiter()
    }

    private func readLiveWaiters() -> [WaiterEntry] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: waitersDir) else {
            return []
        }

        var entries: [WaiterEntry] = []
        for name in names where name.hasSuffix(".entry") {
            let fullPath = "\(waitersDir)/\(name)"
            let pidString = String(name.dropLast(".entry".count))
            guard let wpid = Int32(pidString) else { continue }
            if !isAlive(wpid) {
                unlink(fullPath)
                continue
            }
            guard let content = try? String(contentsOfFile: fullPath, encoding: .utf8) else {
                continue
            }
            let lines = content.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            let checkout = lines.count > 0 ? lines[0] : ""
            let subtitle = lines.count > 1 ? lines[1] : ""
            let message = lines.count > 2 ? lines[2] : ""
            entries.append(
                WaiterEntry(pid: wpid, checkout: checkout, subtitle: subtitle, message: message))
        }
        return entries
    }

    private func acquireNotifyLock() {
        ensureDirectory(stateDir)
        var attempts = 0
        while mkdir(notifyLockDir, 0o700) != 0 {
            attempts += 1
            if attempts >= 50 {
                rmdir(notifyLockDir)
            }
            Thread.sleep(forTimeInterval: 0.02)
        }
    }

    private func releaseNotifyLock() {
        rmdir(notifyLockDir)
    }

    private func ensureDirectory(_ path: String) {
        try? FileManager.default.createDirectory(
            atPath: path, withIntermediateDirectories: true)
    }
}
