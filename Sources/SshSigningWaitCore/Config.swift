import Foundation

public let defaultPromptSoundFile =
    "/System/Library/PrivateFrameworks/ToneLibrary.framework/Versions/A/Resources/AlertTones/EncoreInfinitum/Antic-EncoreInfinitum.caf"

public let defaultRetrySchedule: [Double] = [0, 60, 300, 600, 1800]

public struct SshSigningWaitConfig: Equatable {
    public var idleThreshold: Int
    public var awayCap: Int
    public var awayPollInterval: Double
    public var soundPause: Double
    public var lockPollInterval: Double
    public var retrySchedule: [Double]
    public var soundFile: String
    public var stateDir: String
    public var notifyGroup: String
    public var notifyPrefix: String
    public var promptTimeout: Int
    public var realSshOverride: String?
    public var bakedRealSsh: String?
    public var checkoutOverride: String?
    public var nowCmd: String?
    public var sleepCmd: String?
    public var idleCmd: String?
    public var lockedCmd: String?
    public var watcherActiveCmd: String?
    public var soundCmd: String?
    public var notifyCmd: String?

    public init(
        idleThreshold: Int = 60,
        awayCap: Int = 43200,
        awayPollInterval: Double = 5,
        soundPause: Double = 1,
        lockPollInterval: Double = 1,
        retrySchedule: [Double] = defaultRetrySchedule,
        soundFile: String = defaultPromptSoundFile,
        stateDir: String,
        notifyGroup: String = "ssh-signing-wait",
        notifyPrefix: String = "SSH",
        promptTimeout: Int = 25,
        realSshOverride: String? = nil,
        bakedRealSsh: String? = nil,
        checkoutOverride: String? = nil,
        nowCmd: String? = nil,
        sleepCmd: String? = nil,
        idleCmd: String? = nil,
        lockedCmd: String? = nil,
        watcherActiveCmd: String? = nil,
        soundCmd: String? = nil,
        notifyCmd: String? = nil
    ) {
        self.idleThreshold = idleThreshold
        self.awayCap = awayCap
        self.awayPollInterval = awayPollInterval
        self.soundPause = soundPause
        self.lockPollInterval = lockPollInterval
        self.retrySchedule = retrySchedule
        self.soundFile = soundFile
        self.stateDir = stateDir
        self.notifyGroup = notifyGroup
        self.notifyPrefix = notifyPrefix
        self.promptTimeout = promptTimeout
        self.realSshOverride = realSshOverride
        self.bakedRealSsh = bakedRealSsh
        self.checkoutOverride = checkoutOverride
        self.nowCmd = nowCmd
        self.sleepCmd = sleepCmd
        self.idleCmd = idleCmd
        self.lockedCmd = lockedCmd
        self.watcherActiveCmd = watcherActiveCmd
        self.soundCmd = soundCmd
        self.notifyCmd = notifyCmd
    }

    public static func fromEnvironment(_ env: [String: String], uid: UInt32) -> SshSigningWaitConfig {
        func nonEmpty(_ key: String) -> String? {
            guard let value = env[key], !value.isEmpty else { return nil }
            return value
        }

        func intValue(_ key: String, default fallback: Int) -> Int {
            nonEmpty(key).flatMap(Int.init) ?? fallback
        }

        func doubleValue(_ key: String, default fallback: Double) -> Double {
            nonEmpty(key).flatMap(Double.init) ?? fallback
        }

        let tmpDir = nonEmpty("TMPDIR") ?? "/tmp"
        let trimmedTmp = tmpDir.hasSuffix("/") && tmpDir.count > 1
            ? String(tmpDir.dropLast())
            : tmpDir
        let defaultStateDir = "\(trimmedTmp)/approval-wait-\(uid)"

        let parsedSchedule: [Double]
        if let raw = nonEmpty("APPROVAL_WAIT_RETRY_SCHEDULE") {
            let values = raw.split(whereSeparator: \.isWhitespace).compactMap { Double($0) }
            parsedSchedule = values.isEmpty ? defaultRetrySchedule : values
        } else {
            parsedSchedule = defaultRetrySchedule
        }

        let notifyGroup =
            nonEmpty("SSH_SIGNING_WAIT_NOTIFY_GROUP")
            ?? nonEmpty("APPROVAL_WAIT_NOTIFY_GROUP")
            ?? "ssh-signing-wait"

        let notifyPrefix = nonEmpty("APPROVAL_WAIT_NOTIFY_PREFIX") ?? "SSH"

        return SshSigningWaitConfig(
            idleThreshold: intValue("APPROVAL_WAIT_IDLE_THRESHOLD", default: 60),
            awayCap: intValue("APPROVAL_WAIT_AWAY_CAP", default: 43200),
            awayPollInterval: doubleValue("APPROVAL_WAIT_AWAY_POLL_INTERVAL", default: 5),
            soundPause: doubleValue("APPROVAL_WAIT_SOUND_PAUSE", default: 1),
            lockPollInterval: doubleValue("APPROVAL_WAIT_LOCK_POLL_INTERVAL", default: 1),
            retrySchedule: parsedSchedule,
            soundFile: nonEmpty("APPROVAL_WAIT_SOUND_FILE") ?? defaultPromptSoundFile,
            stateDir: nonEmpty("APPROVAL_WAIT_STATE_DIR") ?? defaultStateDir,
            notifyGroup: notifyGroup,
            notifyPrefix: notifyPrefix,
            promptTimeout: intValue("SSH_SIGNING_WAIT_PROMPT_TIMEOUT", default: 25),
            realSshOverride: nonEmpty("SSH_SIGNING_WAIT_REAL_SSH"),
            bakedRealSsh: nonEmpty("SSH_SIGNING_WAIT_BAKED_REAL_SSH"),
            checkoutOverride: nonEmpty("SSH_SIGNING_WAIT_CHECKOUT"),
            nowCmd: nonEmpty("APPROVAL_WAIT_NOW_CMD"),
            sleepCmd: nonEmpty("APPROVAL_WAIT_SLEEP_CMD"),
            idleCmd: nonEmpty("APPROVAL_WAIT_IDLE_CMD"),
            lockedCmd: nonEmpty("APPROVAL_WAIT_LOCKED_CMD"),
            watcherActiveCmd: nonEmpty("APPROVAL_WAIT_WATCHER_ACTIVE_CMD"),
            soundCmd: nonEmpty("APPROVAL_WAIT_SOUND_CMD"),
            notifyCmd: nonEmpty("APPROVAL_WAIT_NOTIFY_CMD")
        )
    }
}
