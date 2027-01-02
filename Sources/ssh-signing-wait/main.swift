import Darwin
import Foundation
import SshSigningWaitCore

func writeStderr(_ text: String) {
    FileHandle.standardError.write(Data(text.utf8))
}

func detectCheckoutName(override: String?, pathEnv: String) -> String {
    if let override, !override.isEmpty {
        return override
    }
    if let gitPath = pathEnv.split(separator: ":").map({ "\($0)/git" }).first(where: isRegularExecutableFile)
        ?? (isRegularExecutableFile("/usr/bin/git") ? "/usr/bin/git" : nil)
    {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: gitPath)
        process.arguments = ["rev-parse", "--show-toplevel"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        if (try? process.run()) != nil {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            if process.terminationStatus == 0,
                let top = String(data: data, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines),
                !top.isEmpty
            {
                return URL(fileURLWithPath: top).lastPathComponent
            }
        }
    }
    return URL(fileURLWithPath: FileManager.default.currentDirectoryPath).lastPathComponent
}

func execReplace(_ executable: String, arguments: [String]) -> Never {
    let argvStrings = [executable] + arguments
    var cArgs: [UnsafeMutablePointer<CChar>?] = argvStrings.map { strdup($0) }
    cArgs.append(nil)
    execv(executable, &cArgs)
    let err = String(cString: strerror(errno))
    writeStderr("ssh-signing-wait: exec \(executable) failed: \(err)\n")
    exit(126)
}

let envDict = ProcessInfo.processInfo.environment
let pathEnv = envDict["PATH"] ?? ""
let config = SshSigningWaitConfig.fromEnvironment(envDict, uid: getuid())

let selfArg = CommandLine.arguments.first ?? "ssh-signing-wait"
var selfPaths: [String] = []
if selfArg.contains("/") {
    selfPaths.append(selfArg)
}
if let execPath = currentExecutablePath() {
    selfPaths.append(execPath)
}
if let wrapperBin = envDict["SSH_SIGNING_WAIT_SELF_BIN"], !wrapperBin.isEmpty {
    selfPaths.append(wrapperBin)
}

let sshArgs = Array(CommandLine.arguments.dropFirst())

let realSsh: String
switch resolveRealSsh(
    selfPaths: selfPaths,
    override: config.realSshOverride,
    baked: config.bakedRealSsh,
    pathEnv: pathEnv,
    canonicalize: canonicalizePath,
    isExecutableFile: isRegularExecutableFile
) {
case .success(let path):
    realSsh = path
case .failure(let error):
    writeStderr("\(error.message)\n")
    exit(126)
}

let invocation = parseSshArgs(sshArgs)
guard case .connect(let destination, let remoteHost) = invocation else {
    execReplace(realSsh, arguments: sshArgs)
}

let systemEnv = SystemApprovalEnvironment(config: config, pathEnv: pathEnv)

// Clean up lock and waiter entry on SIGINT / SIGTERM.
signal(SIGINT, SIG_IGN)
signal(SIGTERM, SIG_IGN)
let sigQueue = DispatchQueue(label: "ssh-signing-wait.signals")
let sigIntSource = DispatchSource.makeSignalSource(signal: SIGINT, queue: sigQueue)
sigIntSource.setEventHandler {
    systemEnv.cleanup()
    exit(130)
}
sigIntSource.resume()

let sigTermSource = DispatchSource.makeSignalSource(signal: SIGTERM, queue: sigQueue)
sigTermSource.setEventHandler {
    systemEnv.cleanup()
    exit(143)
}
sigTermSource.resume()

let checkout = detectCheckoutName(override: config.checkoutOverride, pathEnv: pathEnv)

let status = runWithRetries(
    checkout: checkout,
    subtitle: remoteHost,
    message: destination,
    executable: realSsh,
    arguments: sshArgs,
    config: config,
    env: systemEnv,
    reportStderr: writeStderr
)

exit(status)
