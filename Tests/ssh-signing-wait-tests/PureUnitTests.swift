import Foundation
import SshSigningWaitCore

func pureUnitTests(_ run: TestRun) {
    run.test("parseSshArgs extracts destination and remote host") {
        run.expectEqual(
            parseSshArgs(["-o", "BatchMode=no", "git@github.com", "git-receive-pack", "repo.git"]),
            .connect(destination: "git@github.com", remoteHost: "github.com")
        )
        run.expectEqual(
            parseSshArgs(["-oSendEnv=GIT_PROTOCOL", "ssh://alice@example.com:2222/org/repo.git"]),
            .connect(
                destination: "ssh://alice@example.com:2222/org/repo.git",
                remoteHost: "example.com"
            )
        )
        run.expectEqual(
            parseSshArgs(["--", "-odd-host"]),
            .connect(destination: "-odd-host", remoteHost: "-odd-host")
        )
    }

    run.test("parseSshArgs marks passthrough for -V, -G, -Q, flag clusters, and no host") {
        run.expectEqual(parseSshArgs([]), .passthrough)
        run.expectEqual(parseSshArgs(["-V"]), .passthrough)
        run.expectEqual(parseSshArgs(["-G", "github.com"]), .passthrough)
        run.expectEqual(parseSshArgs(["-Q", "cipher"]), .passthrough)
        run.expectEqual(parseSshArgs(["-vG", "github.com"]), .passthrough)
        run.expectEqual(
            parseSshArgs(["-oVerbose=yes", "git@github.com"]),
            .connect(destination: "git@github.com", remoteHost: "github.com")
        )
        run.expectEqual(parseSshArgs(["-p", "2222"]), .passthrough)
    }

    run.test("classifySshFailure distinguishes timeouts, refusals, broken pipe, and other errors") {
        run.expect(
            classifySshFailure(
                exitCode: 255,
                stderr: "client_loop: send disconnect: Broken pipe\n",
                elapsedSeconds: 0,
                promptTimeout: 25
            )
        )
        run.expect(
            classifySshFailure(
                exitCode: 255,
                stderr: "sign_and_send_pubkey: signing failed for ED25519 \"key\": agent refused operation\n",
                elapsedSeconds: 25,
                promptTimeout: 25
            )
        )
        run.expect(
            !classifySshFailure(
                exitCode: 255,
                stderr: "sign_and_send_pubkey: signing failed for ED25519 \"key\": agent refused operation\n",
                elapsedSeconds: 2,
                promptTimeout: 25
            )
        )
        run.expect(
            !classifySshFailure(
                exitCode: 255,
                stderr: "ssh: Could not resolve hostname nope.invalid\n",
                elapsedSeconds: 30,
                promptTimeout: 25
            )
        )
    }

    run.test("collateNotification sorts, deduplicates, suppresses unchanged, and removes when empty") {
        let alpha = WaiterEntry(
            pid: 101, checkout: "checkout-alpha", subtitle: "github.com", message: "git@github.com")
        let beta = WaiterEntry(
            pid: 102, checkout: "checkout-beta", subtitle: "github.com", message: "git@github.com")

        let first = collateNotification(
            waiters: [alpha], prefix: "SSH", group: "ssh-signing-wait", lastPayloadKey: nil)
        let expectedFirst = NotificationPayload(
            title: "SSH · checkout-alpha",
            subtitle: "github.com",
            message: "git@github.com",
            group: "ssh-signing-wait"
        )
        run.expectEqual(first.decision, .send(expectedFirst))
        run.expectEqual(first.nextPayloadKey, expectedFirst.key)

        let unchanged = collateNotification(
            waiters: [alpha], prefix: "SSH", group: "ssh-signing-wait",
            lastPayloadKey: first.nextPayloadKey)
        run.expectEqual(unchanged.decision, .none)

        let both = collateNotification(
            waiters: [beta, alpha], prefix: "SSH", group: "ssh-signing-wait",
            lastPayloadKey: first.nextPayloadKey)
        let expectedBoth = NotificationPayload(
            title: "SSH · checkout-alpha, checkout-beta",
            subtitle: "github.com",
            message: "git@github.com",
            group: "ssh-signing-wait"
        )
        run.expectEqual(both.decision, .send(expectedBoth))

        let removed = collateNotification(
            waiters: [], prefix: "SSH", group: "ssh-signing-wait",
            lastPayloadKey: both.nextPayloadKey)
        run.expectEqual(removed.decision, .remove(group: "ssh-signing-wait"))
        run.expectEqual(removed.nextPayloadKey, nil)

        let alreadyEmpty = collateNotification(
            waiters: [], prefix: "SSH", group: "ssh-signing-wait", lastPayloadKey: nil)
        run.expectEqual(alreadyEmpty.decision, .none)
    }

    run.test("resolveRealSsh skips wrapper symlinks and rejects self-recursion") {
        let canonicalMap: [String: String] = [
            "/nix/store/pkg/share/shim/ssh": "/nix/store/pkg/bin/ssh-signing-wait",
            "/nix/store/pkg/bin/ssh": "/nix/store/pkg/bin/ssh-signing-wait",
            "/nix/store/pkg/bin/ssh-signing-wait": "/nix/store/pkg/bin/ssh-signing-wait",
            "/real/bin/ssh": "/real/bin/ssh",
        ]
        let executables: Set<String> = [
            "/nix/store/pkg/share/shim/ssh",
            "/nix/store/pkg/bin/ssh",
            "/real/bin/ssh",
        ]

        let resolved = resolveRealSsh(
            selfPaths: ["/nix/store/pkg/share/shim/ssh", "/nix/store/pkg/bin/ssh-signing-wait"],
            override: nil,
            baked: nil,
            pathEnv: "/nix/store/pkg/share/shim:/real/bin",
            canonicalize: { canonicalMap[$0] ?? $0 },
            isExecutableFile: { executables.contains($0) }
        )
        run.expectEqual(resolved, .success("/real/bin/ssh"))

        let selfOverride = resolveRealSsh(
            selfPaths: ["/nix/store/pkg/bin/ssh-signing-wait"],
            override: "/nix/store/pkg/bin/ssh",
            baked: nil,
            pathEnv: "/real/bin",
            canonicalize: { canonicalMap[$0] ?? $0 },
            isExecutableFile: { executables.contains($0) }
        )
        run.expectEqual(selfOverride, .failure(.resolvesToWrapper("/nix/store/pkg/bin/ssh")))

        let notExec = resolveRealSsh(
            selfPaths: ["/nix/store/pkg/bin/ssh-signing-wait"],
            override: "/missing/ssh",
            baked: nil,
            pathEnv: "",
            canonicalize: { $0 },
            isExecutableFile: { _ in false }
        )
        run.expectEqual(notExec, .failure(.notExecutable("/missing/ssh")))
    }
}
