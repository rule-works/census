import Census
import Git
import GitHub_API
import HTTP_Router_Interface
import IETF_RFC_9110
import JSON
import Sweep
import Testing

@testable import Census_Server

@Suite struct `Census.Server.CLI.Settings Tests` {
    let sha = Git.Object.ID(rawValue: "0123456789abcdef0123456789abcdef01234567")!

    @Test func `a repository with a description and the standard ci.yml is green`() {
        let line = Census.Server.Settings(description: "A package.", workflow: .standard).line(owner: "invented", name: "a", sha: sha)
        #expect(line.check.state == .green)
        #expect(line.check.detail == "the repository has a description, ci.yml is the standard one")
        #expect(line.standing == .init(described: true, ci: "standard"))
    }

    @Test func `each repository of heads.json is read at the owner its line names`() {
        let document: JSON = .array([
            .object([("name", .string("stripe")), ("owner", .string("rule-interfaces")), ("sha", .string(sha.description))]),
            .object([("name", .string("json")), ("sha", .string(sha.description))]),
        ])
        let heads = Census.Server.CLI.Settings.heads(owner: "rule-codes", document)
        #expect(heads["rule-interfaces/stripe"]?.sha == sha.description)
        #expect(heads["rule-codes/json"]?.owner == "rule-codes")
    }

    @Test func `two repositories of one name are both read, and one is asked by its owner`() {
        let heads = Census.Server.CLI.Settings.heads(
            owner: "rule-codes",
            .array([
                .object([("name", .string("github")), ("owner", .string("rule-interfaces")), ("sha", .string(sha.description))]),
                .object([("name", .string("github")), ("sha", .string(sha.description))]),
            ])
        )
        func chosen(_ only: [String]) -> [String] {
            Census.Server.CLI.Settings.chosen(Array(heads.values), only: only, slice: 0, of: 1).map(\.repository)
        }
        #expect(chosen([]) == ["rule-codes/github", "rule-interfaces/github"])
        #expect(chosen(["github"]) == ["rule-codes/github", "rule-interfaces/github"])
        #expect(chosen(["rule-interfaces/github"]) == ["rule-interfaces/github"])
        #expect(chosen(["rule-codes/github rule-interfaces/github"]) == ["rule-codes/github", "rule-interfaces/github"])
        #expect(chosen([""]) == ["rule-codes/github", "rule-interfaces/github"])
    }

    @Test func `a public repository of an owner --also names is read beside those of heads.json, and once`() {
        func placed(_ owner: GitHub.API.Owner.Login, _ name: GitHub.API.Repository.Name, _ visibility: GitHub.API.Repository.Visibility = .public, archived: Bool = false) -> Census.Placement {
            .init(repository: .init(owner: owner, name: name), visibility: visibility, archived: archived)
        }
        let heads = Census.Server.CLI.Settings.heads(
            .array([.object([("name", .string("stripe")), ("owner", .string("rule-interfaces")), ("sha", .string(sha.description))])])
        )
        let placements = [
            placed("rule-interfaces", ".github"),
            placed("rule-interfaces", "Stripe"),
            placed("rule-interfaces", "hidden", .private),
            placed("rule-interfaces", "old", archived: true),
            placed("rule-codes", ".github"),
        ]
        #expect(Census.Server.CLI.Settings.unswept(placements, owners: ["Rule-Interfaces"], beside: heads) == [.init(owner: "rule-interfaces", name: ".github", sha: "")])
        #expect(Census.Server.CLI.Settings.unswept(placements, owners: [], beside: heads).isEmpty)
    }

    @Test func `a repository with no description is red`() {
        for description in [nil, "", "  "] as [String?] {
            let line = Census.Server.Settings(description: description, workflow: .standard).line(owner: "invented", name: "a", sha: sha)
            #expect(line.check.state == .red)
            #expect(line.check.detail == "the repository has no description")
        }
    }

    @Test func `a repository GitHub did not answer about is not run`() {
        let line = Census.Server.Settings.notrun(owner: "invented", name: "a", sha: sha, detail: "GitHub did not answer")
        #expect(line.check.state == .notrun)
        #expect(line.check.sha == sha)
        #expect(line.check.owner == "invented")
    }

    @Test func `a slice holds every n-th name of the sorted list, and the slices hold every name once`() {
        let names = ["e", "a", "d", "b", "c"]
        #expect(Census.Server.Settings.slice(names, number: 1, of: 2) == ["b", "d"])
        #expect(Census.Server.Settings.slice(names, number: 26, of: 2) == ["a", "c", "e"])
        #expect(Census.Server.Settings.slice(names, number: 7, of: 1) == ["a", "b", "c", "d", "e"])
    }

    @Test func `a ci.yml is standard only when it is the standard one, whatever its line endings and trailing blank space`() {
        let standard = Census.Server.Settings.standardWorkflow
        #expect(Census.Server.Settings.workflow(of: standard) == .standard)
        #expect(Census.Server.Settings.workflow(of: standard + "\n\n") == .standard)
        #expect(Census.Server.Settings.workflow(of: standard.split(separator: "\n", omittingEmptySubsequences: false).joined(separator: "\r\n")) == .standard)
        #expect(Census.Server.Settings.workflow(of: standard + "\n  live:\n    if: false\nenv:\n  A: b\n") == .differs)
        #expect(Census.Server.Settings.workflow(of: standard + "\n    secrets: inherit\n") == .differs)
        #expect(Census.Server.Settings.workflow(of: standard.split(separator: "workflow_dispatch:").joined(separator: "workflow_call:")) == .differs)
        #expect(Census.Server.Settings.workflow(of: nil) == .missing)
    }

    @Test func `the job ci may pass inputs to the shared workflow`() {
        let standard = Census.Server.Settings.standardWorkflow
        let database = standard + "\n    # A server.\n    with:\n      service-image: postgres:18\n      service-tls: true\n"
        #expect(Census.Server.Settings.workflow(of: database) == .standard)
        #expect(Census.Server.Settings.workflow(of: standard + "\n    with:\n      windows: true\n") == .standard)
    }

    @Test func `jobs of a repository's own may follow the job ci`() {
        let standard = Census.Server.Settings.standardWorkflow
        let own = "\n\n  # A second build.\n  windows:\n    runs-on: windows-latest\n    steps:\n      - run: swift test\n"
        #expect(Census.Server.Settings.workflow(of: standard + own) == .standard)
        #expect(Census.Server.Settings.workflow(of: standard + "\n    with:\n      windows: true" + own) == .standard)
        #expect(Census.Server.Settings.workflow(of: own) == .differs)
    }

    @Test func `the ci.yml is asked of a package repository of an integrated class, or of none stated`() async {
        func asked(_ stated: Census.Repository.Class?, holding files: [String: String]) async -> Census.Server.Settings.Workflow? {
            await Census.Server.CLI.Settings.workflow(class: stated) { path in files[path].map { .holds($0) } ?? .absent }
        }
        let package = ["Package.swift": "// swift-tools-version: 6.4"]
        for stated in [Census.Repository.Class.atom, .standard, .composition, .extensions, .control, nil] {
            #expect(await asked(stated, holding: package) == .missing)
        }
        for stated in [Census.Repository.Class.fork, .product, Census.Repository.Class.none] {
            #expect(await asked(stated, holding: package) == nil)
        }
        #expect(await asked(.control, holding: [:]) == nil)
        #expect(await asked(nil, holding: [:]) == nil)
        var whole = package
        whole[".github/workflows/ci.yml"] = Census.Server.Settings.standardWorkflow
        #expect(await asked(.atom, holding: whole) == .standard)
        #expect(await Census.Server.CLI.Settings.workflow(class: .atom) { _ in .unanswered } == .unanswered)
        #expect(await Census.Server.CLI.Settings.workflow(class: .atom) { path in path == "Package.swift" ? .holds("") : .unanswered } == .unanswered)
    }

    @Test func `a repository's class is found by its name in any case`() {
        let placed = Census.Placement(
            repository: .init(owner: "Rule-Forks", name: "A"),
            visibility: .public,
            archived: false,
            statement: .init(class: .fork)
        )
        #expect(Census.Server.CLI.Settings.classes([placed]) == ["rule-forks/a": .fork])
    }

    @Test func `a missing or different ci.yml is red, and one not asked is not`() {
        func line(_ workflow: Census.Server.Settings.Workflow?) -> Sweep::Sweep.Settings {
            Census.Server.Settings(described: true, workflow: workflow).line(owner: "invented", name: "a", sha: sha)
        }
        #expect(line(nil).check.state == .green)
        #expect(line(nil).check.detail == "the repository has a description")
        #expect(line(nil).standing?.ci == nil)
        #expect(line(.missing).check.state == .red)
        #expect(line(.missing).check.detail == "no ci.yml")
        #expect(line(.differs).check.state == .red)
        #expect(line(.differs).check.detail == "ci.yml differs from the standard one")
        #expect(line(.differs).standing?.ci == "differs")
    }

    @Test func `a ci.yml asked and not answered is not run, and red when the description is missing too`() {
        let line = Census.Server.Settings(described: true, workflow: .unanswered).line(owner: "invented", name: "a", sha: sha)
        #expect(line.check.state == .notrun)
        #expect(line.check.detail == "GitHub did not answer about ci.yml")
        #expect(line.standing?.ci == "unanswered")
        let undescribed = Census.Server.Settings(described: false, workflow: .unanswered).line(owner: "invented", name: "a", sha: sha)
        #expect(undescribed.check.state == .red)
        #expect(undescribed.check.detail == "the repository has no description, GitHub did not answer about ci.yml")
    }

    @Test func `the made-up repository of settings fails for its stated reason, and one made to pass is refused`() {
        #expect(Census.Server.Settings.fails())
        #expect(!Census.Server.Settings.fails(description: "A package."))
        #expect(!Census.Server.Settings.fails(ci: Census.Server.Settings.standardWorkflow))
        #expect(
            !Census.Server.Settings.fails(description: "A package.", ci: Census.Server.Settings.standardWorkflow)
        )
    }

    @Test func `settings lines are not measured when the made-up repository passes`() {
        let line = Census.Server.Settings(description: "A package.", workflow: .standard).line(owner: "invented", name: "a", sha: sha)
        #expect(Census.Server.Settings.counted(line, holds: true) == line)
        let refused = Census.Server.Settings.counted(line, holds: false)
        #expect(refused.check.state == .notrun)
        #expect(refused.check.detail == Census.Controls.unmeasured)
        #expect(refused.standing == nil)
    }

    @Test func `census controls names each check it decides and whether it measures`() {
        let checks = ["settings", "conformances", "lint", "replay", "package-cycle", "unlinked-parts", "body-copy"]
        #expect(Census.Server.CLI.Controls.lines() == checks.map { "\($0) measured" })
        #expect(Census.Server.CLI.Controls.lines(settings: false).first == "settings unmeasured")
    }

    static func refused(described: String? = nil) async -> Sweep::Sweep.Settings? {
        await Census.Server.CLI.Settings.line(
            of: .init(owner: "invented", name: "a", sha: "0123456789abcdef0123456789abcdef01234567"),
            described: described,
            github: GitHub.API(sending: { _ in
                `Census.Server Tests`.answer(.forbidden, .object([("message", .string("Resource not accessible"))]))
            })
        ) { _ in .standard }
    }

    @Test func `a repository GitHub refuses is not run`() async {
        let line = await Self.refused()
        #expect(line?.check.state == .notrun)
        #expect(line?.standing == nil)
    }

    @Test func `a repository whose description the inventory holds is read without asking GitHub for it`() async {
        let line = await Self.refused(described: "A package.")
        #expect(line?.check.state == .green)
        #expect(line?.standing == .init(described: true, ci: "standard"))
    }

    @Test func `the inventory's descriptions are found by name in any case, and a blank one is none`() {
        func placed(_ name: String, _ description: String?) -> Census.Placement {
            .init(repository: .init(owner: "Invented", name: .init(name)), visibility: .public, archived: false, description: description)
        }
        let held = Census.Server.CLI.Settings.descriptions([placed("A", "A package."), placed("b", " "), placed("c", nil)])
        #expect(held == ["invented/a": "A package."])
    }
}
