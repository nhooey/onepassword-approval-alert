// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "onepassword-dialog-watcher",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "onepassword-dialog-watcher", targets: ["onepassword-dialog-watcher"]),
        .executable(name: "ssh-signing-wait", targets: ["ssh-signing-wait"]),
    ],
    targets: [
        .target(name: "OnePasswordDialogWatcherCore"),
        .executableTarget(
            name: "onepassword-dialog-watcher",
            dependencies: ["OnePasswordDialogWatcherCore"]
        ),
        .target(name: "SshSigningWaitCore"),
        .executableTarget(
            name: "ssh-signing-wait",
            dependencies: ["SshSigningWaitCore"]
        ),
        // Plain executables rather than XCTest targets: nixpkgs' swiftpm
        // has no XCTest runner on macOS.
        .executableTarget(
            name: "onepassword-dialog-watcher-tests",
            dependencies: ["OnePasswordDialogWatcherCore"],
            path: "Tests/onepassword-dialog-watcher-tests"
        ),
        .executableTarget(
            name: "ssh-signing-wait-tests",
            dependencies: ["SshSigningWaitCore"],
            path: "Tests/ssh-signing-wait-tests"
        ),
    ]
)
