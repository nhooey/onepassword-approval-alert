import Foundation

public struct CommandResult: Equatable {
    public var exitCode: Int32
    public var stderr: String

    public init(exitCode: Int32, stderr: String) {
        self.exitCode = exitCode
        self.stderr = stderr
    }
}

public protocol ApprovalEnvironment {
    func now() -> Int
    func sleep(seconds: Double)
    func idleSeconds() -> Int
    func isScreenLocked() -> Bool
    func isDialogWatcherActive() -> Bool
    func playPromptSound(path: String)
    func acquireLock()
    func releaseLock()
    func shouldRefreshCollationOnJoin() -> Bool
    func registerWaiter(checkout: String, subtitle: String, message: String)
    func unregisterWaiter()
    func updateCollatedNotification()
    func runCommand(_ executable: String, arguments: [String]) -> CommandResult
}

public func isUserAway(config: SshSigningWaitConfig, env: ApprovalEnvironment) -> Bool {
    if env.isScreenLocked() {
        return true
    }
    return env.idleSeconds() >= config.idleThreshold
}

/// Blocks while the user is idle or the screen is locked, returning `false`
/// (exit code 124) if the user stays away for `config.awayCap` seconds.
public func waitUntilActive(
    config: SshSigningWaitConfig,
    env: ApprovalEnvironment,
    reportStderr: (String) -> Void
) -> Bool {
    let startTs = env.now()
    while isUserAway(config: config, env: env) {
        let nowTs = env.now()
        let elapsed = nowTs - startTs
        if elapsed >= config.awayCap {
            reportStderr(
                "\(config.notifyPrefix): user away for \(elapsed) s (cap \(config.awayCap) s); giving up\n"
            )
            return false
        }
        let remaining = Double(config.awayCap - elapsed)
        let step = min(config.awayPollInterval, remaining)
        env.sleep(seconds: step)
    }
    return true
}

/// Runs the target command with away-waiting, machine-wide locking, collated
/// notifications, pre-prompt sound, and retry scheduling.
public func runWithRetries(
    checkout: String,
    subtitle: String,
    message: String,
    executable: String,
    arguments: [String],
    config: SshSigningWaitConfig,
    env: ApprovalEnvironment,
    reportStderr: (String) -> Void
) -> Int32 {
    env.registerWaiter(checkout: checkout, subtitle: subtitle, message: message)
    defer {
        env.releaseLock()
        env.unregisterWaiter()
    }

    if env.shouldRefreshCollationOnJoin() {
        env.updateCollatedNotification()
    }

    var lastExitCode: Int32 = 1
    for delay in config.retrySchedule {
        if delay > 0 {
            env.sleep(seconds: delay)
        }

        if !waitUntilActive(config: config, env: env, reportStderr: reportStderr) {
            return 124
        }

        env.acquireLock()
        env.updateCollatedNotification()

        if !env.isDialogWatcherActive() {
            env.playPromptSound(path: config.soundFile)
            env.sleep(seconds: config.soundPause)
        }

        let attemptStart = env.now()
        let result = env.runCommand(executable, arguments: arguments)
        let attemptEnd = env.now()
        let elapsed = attemptEnd - attemptStart

        env.releaseLock()

        lastExitCode = result.exitCode
        if result.exitCode == 0 {
            return 0
        }

        let shouldRetry = classifySshFailure(
            exitCode: result.exitCode,
            stderr: result.stderr,
            elapsedSeconds: elapsed,
            promptTimeout: config.promptTimeout
        )
        if !shouldRetry {
            return result.exitCode
        }
    }

    return lastExitCode
}
