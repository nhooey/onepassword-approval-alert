import Foundation

public enum RealSshError: Error, Equatable {
    case notFound
    case notExecutable(String)
    case resolvesToWrapper(String)

    public var message: String {
        switch self {
        case .notFound:
            return "ssh-signing-wait: real ssh binary not found"
        case .notExecutable(let path):
            return "ssh-signing-wait: real ssh binary is not executable: \(path)"
        case .resolvesToWrapper(let path):
            return "ssh-signing-wait: real ssh binary resolves to this wrapper: \(path)"
        }
    }
}

/// Resolves the real `ssh` binary without self-recursing into the wrapper.
public func resolveRealSsh(
    selfPaths: [String],
    override: String?,
    baked: String?,
    pathEnv: String,
    canonicalize: (String) -> String,
    isExecutableFile: (String) -> Bool
) -> Result<String, RealSshError> {
    let selfReals = Set(selfPaths.filter { !$0.isEmpty }.map(canonicalize))
    let candidate: String?

    if let override, !override.isEmpty {
        candidate = override
    } else if let baked, !baked.isEmpty {
        candidate = baked
    } else {
        var found: String?
        for dir in pathEnv.split(separator: ":", omittingEmptySubsequences: true) {
            let path = "\(dir)/ssh"
            if isExecutableFile(path), !selfReals.contains(canonicalize(path)) {
                found = path
                break
            }
        }
        if found == nil, isExecutableFile("/usr/bin/ssh") {
            found = "/usr/bin/ssh"
        }
        candidate = found
    }

    guard let candidate, !candidate.isEmpty else {
        return .failure(.notFound)
    }
    guard isExecutableFile(candidate) else {
        return .failure(.notExecutable(candidate))
    }
    guard !selfReals.contains(canonicalize(candidate)) else {
        return .failure(.resolvesToWrapper(candidate))
    }
    return .success(candidate)
}
