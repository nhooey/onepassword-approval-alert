import Foundation
import SshSigningWaitCore

private final class MockEnvironment: ApprovalEnvironment {
    var clock: Int = 1000
    var sleeps: [Double] = []
    var sounds: [String] = []
    var notifications: [NotificationDecision] = []
    var lockAcquires: Int = 0
    var lockReleases: Int = 0
    var lockHeld = false
    var waiterRegistered = false
    var attempts: Int = 0

    var idleProvider: (Int) -> Int = { _ in 0 }
    var lockedProvider: (Int) -> Bool = { _ in false }
    var watcherActive: Bool = false
    var commandHandler: (Int, String, [String]) -> CommandResult = { _, _, _ in
        CommandResult(exitCode: 0, stderr: "")
    }

    private var currentWaiter: WaiterEntry?
    private var lastPayloadKey: String?
    private let prefix: String
    private let group: String

    init(prefix: String = "SSH", group: String = "ssh-signing-wait") {
        self.prefix = prefix
        self.group = group
    }

    func now() -> Int { clock }

    func sleep(seconds: Double) {
        guard seconds > 0 else { return }
        sleeps.append(seconds)
        clock += Int(seconds)
    }

    func idleSeconds() -> Int { idleProvider(clock) }
    func isScreenLocked() -> Bool { lockedProvider(clock) }
    func isDialogWatcherActive() -> Bool { watcherActive }

    func playPromptSound(path: String) {
        sounds.append(path)
    }

    func acquireLock() {
        lockAcquires += 1
        lockHeld = true
    }

    func releaseLock() {
        if lockHeld {
            lockReleases += 1
            lockHeld = false
        }
    }

    func shouldRefreshCollationOnJoin() -> Bool { false }

    func registerWaiter(checkout: String, subtitle: String, message: String) {
        currentWaiter = WaiterEntry(pid: 1, checkout: checkout, subtitle: subtitle, message: message)
        waiterRegistered = true
    }

    func unregisterWaiter() {
        guard waiterRegistered else { return }
        currentWaiter = nil
        waiterRegistered = false
        updateCollatedNotification()
    }

    func updateCollatedNotification() {
        let waiters = currentWaiter.map { [$0] } ?? []
        let (decision, nextKey) = collateNotification(
            waiters: waiters, prefix: prefix, group: group, lastPayloadKey: lastPayloadKey)
        lastPayloadKey = nextKey
        if decision != .none {
            notifications.append(decision)
        }
    }

    func runCommand(_ executable: String, arguments: [String]) -> CommandResult {
        attempts += 1
        return commandHandler(attempts, executable, arguments)
    }
}

func runnerTests(_ run: TestRun) {
    func baseConfig() -> SshSigningWaitConfig {
        SshSigningWaitConfig(stateDir: "/tmp/unused")
    }

    run.test("active user before the run invokes ssh immediately") {
        let env = MockEnvironment()
        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(env.attempts, 1)
        run.expectEqual(env.sleeps, [1])
    }

    run.test("idle user waits until input resumes then invokes ssh") {
        let env = MockEnvironment()
        env.idleProvider = { now in now < 1015 ? 90 : 5 }

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(env.attempts, 1)
        run.expectEqual(env.clock, 1016)
    }

    run.test("locked screen waits until unlocked even when idle time is zero") {
        let env = MockEnvironment()
        env.lockedProvider = { now in now < 1010 }

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(env.attempts, 1)
        run.expectEqual(env.clock, 1011)
    }

    run.test("away cap gives up after 12 hours away without calling ssh") {
        let env = MockEnvironment()
        env.lockedProvider = { _ in true }
        var cfg = baseConfig()
        cfg.awayPollInterval = 3600
        var stderrOut = ""

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: cfg,
            env: env,
            reportStderr: { stderrOut += $0 }
        )
        run.expectEqual(rc, 124)
        run.expectEqual(env.attempts, 0)
        run.expectEqual(env.clock, 44200)
        run.expect(stderrOut.contains("43200 s"))
    }

    run.test("plays prompt sound and 1 s pause when dialog watcher is inactive") {
        let env = MockEnvironment()
        env.watcherActive = false

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(env.sounds.count, 1)
        run.expectEqual(env.sleeps, [1])
    }

    run.test("plays no sound when onepassword-dialog-watcher is active") {
        let env = MockEnvironment()
        env.watcherActive = true

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(env.sounds, [])
        run.expectEqual(env.sleeps, [])
    }

    run.test("agent refused operation timeout twice then succeeds follows retry schedule") {
        let env = MockEnvironment()
        env.watcherActive = true
        env.commandHandler = { attempt, _, _ in
            if attempt <= 2 {
                env.clock += 30
                return CommandResult(
                    exitCode: 255,
                    stderr: "sign_and_send_pubkey: signing failed for ED25519 \"key\" from agent: agent refused operation\n"
                )
            }
            return CommandResult(exitCode: 0, stderr: "")
        }

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(env.attempts, 3)
        run.expectEqual(env.sleeps, [60, 300])
    }

    run.test("all timeouts exhaust full 0 1 5 10 30 minute retry schedule") {
        let env = MockEnvironment()
        env.watcherActive = true
        env.commandHandler = { _, _, _ in
            env.clock += 30
            return CommandResult(exitCode: 255, stderr: "agent refused operation\n")
        }

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 255)
        run.expectEqual(env.attempts, 5)
        run.expectEqual(env.sleeps, [60, 300, 600, 1800])
    }

    run.test("fast user refusal exits immediately without retrying") {
        let env = MockEnvironment()
        env.watcherActive = true
        env.commandHandler = { _, _, _ in
            env.clock += 2
            return CommandResult(
                exitCode: 255,
                stderr: "sign_and_send_pubkey: signing failed for ED25519 \"key\" from agent: agent refused operation\n"
            )
        }

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 255)
        run.expectEqual(env.attempts, 1)
        run.expectEqual(env.sleeps, [])
    }

    run.test("Broken pipe retries even when fast and succeeds on retry") {
        let env = MockEnvironment()
        env.watcherActive = true
        env.commandHandler = { attempt, _, _ in
            if attempt == 1 {
                return CommandResult(
                    exitCode: 255,
                    stderr: "client_loop: send disconnect: Broken pipe\n"
                )
            }
            return CommandResult(exitCode: 0, stderr: "")
        }

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(env.attempts, 2)
        run.expectEqual(env.sleeps, [60])
    }

    run.test("non-retryable ssh failure exits immediately with original exit code") {
        let env = MockEnvironment()
        env.watcherActive = true
        env.commandHandler = { _, _, _ in
            CommandResult(exitCode: 255, stderr: "ssh: Could not resolve hostname nope.invalid\n")
        }

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "nope.invalid",
            message: "nope.invalid",
            executable: "/stub/ssh",
            arguments: ["nope.invalid"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 255)
        run.expectEqual(env.attempts, 1)
        run.expectEqual(env.sleeps, [])
    }

    run.test("single checkout sends expected notification and removes it when done") {
        let env = MockEnvironment()
        env.watcherActive = true

        let rc = runWithRetries(
            checkout: "demo-repo",
            subtitle: "github.com",
            message: "git@github.com",
            executable: "/stub/ssh",
            arguments: ["-o", "BatchMode=no", "git@github.com", "git-receive-pack", "repo.git"],
            config: baseConfig(),
            env: env,
            reportStderr: { _ in }
        )
        run.expectEqual(rc, 0)
        run.expectEqual(
            env.notifications,
            [
                .send(
                    NotificationPayload(
                        title: "SSH · demo-repo",
                        subtitle: "github.com",
                        message: "git@github.com",
                        group: "ssh-signing-wait"
                    )
                ),
                .remove(group: "ssh-signing-wait"),
            ]
        )
    }
}
