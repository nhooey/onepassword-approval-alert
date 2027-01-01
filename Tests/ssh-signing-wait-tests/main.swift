import Foundation

maybeRunStubMode()

let run = TestRun()
pureUnitTests(run)
runnerTests(run)
integrationTests(run)

if run.failed.isEmpty {
    print("all tests passed")
} else {
    print("\(run.failed.count) failed: \(run.failed.joined(separator: ", "))")
    exit(1)
}
