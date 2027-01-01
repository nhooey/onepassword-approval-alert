import Foundation

public enum SshInvocation: Equatable {
    case passthrough
    case connect(destination: String, remoteHost: String)
}

private let sshValueOptions: Set<Character> = Set("BbcDEeFIiJLlmOoPpRSWw")
private let sshAttachedArgOptions: Set<Character> = sshValueOptions.union(["Q"])
private let sshPassthroughOptions: Set<String> = ["-V", "-G", "-Q"]

/// Parses `ssh` arguments to find the destination without modifying them.
/// Returns `.passthrough` for `-V`, `-G`, `-Q`, flag clusters containing `V`
/// or `G` (outside attached-argument options), or when no destination exists.
public func parseSshArgs(_ args: [String]) -> SshInvocation {
    var expectValue = false
    var afterDashDash = false

    for arg in args {
        if afterDashDash {
            return .connect(destination: arg, remoteHost: extractRemoteHost(arg))
        }
        if expectValue {
            expectValue = false
            continue
        }
        if arg == "--" {
            afterDashDash = true
            continue
        }
        if sshPassthroughOptions.contains(arg) {
            return .passthrough
        }
        if arg.count == 2, arg.first == "-", let flag = arg.last, sshValueOptions.contains(flag) {
            expectValue = true
            continue
        }
        if arg.hasPrefix("-"), arg.count > 1 {
            let flags = arg.dropFirst()
            if let firstFlag = flags.first, !sshAttachedArgOptions.contains(firstFlag),
                flags.contains("V") || flags.contains("G")
            {
                return .passthrough
            }
            continue
        }
        return .connect(destination: arg, remoteHost: extractRemoteHost(arg))
    }

    return .passthrough
}

/// Extracts the remote hostname from an `ssh` destination such as
/// `git@github.com` or `ssh://user@host:2222/path`.
public func extractRemoteHost(_ destination: String) -> String {
    var host = destination
    if host.hasPrefix("ssh://") {
        host = String(host.dropFirst("ssh://".count))
    }
    if let atIndex = host.firstIndex(of: "@") {
        host = String(host[host.index(after: atIndex)...])
    }
    if let slashIndex = host.firstIndex(of: "/") {
        host = String(host[..<slashIndex])
    }
    if let colonIndex = host.firstIndex(of: ":") {
        host = String(host[..<colonIndex])
    }
    return host
}
