import Foundation

/// Classifies whether a failed `ssh` invocation should be retried.
///
/// - `Broken pipe` is always retryable, even when it fails quickly.
/// - `agent refused operation` and `sign_and_send_pubkey: signing failed` are
///   retryable only when the attempt lasted at least `promptTimeout` seconds;
///   faster failures represent an explicit user refusal and exit immediately.
/// - All other failures are non-retryable.
public func classifySshFailure(
    exitCode _: Int32,
    stderr: String,
    elapsedSeconds: Int,
    promptTimeout: Int
) -> Bool {
    let lowered = stderr.lowercased()
    if lowered.contains("broken pipe") {
        return true
    }
    if lowered.contains("agent refused operation")
        || lowered.contains("sign_and_send_pubkey: signing failed")
    {
        return elapsedSeconds >= promptTimeout
    }
    return false
}
