import Census
@testable import Census_Server
import Git
import GitHub
import HTTP
import HTTP_Router
import HTTP_Router_Interface
import IETF_RFC_9110
import JSON
import Sweep
import Testing

@Suite struct `Census.Server.CLI.Settings Tests` {
    let sha = Git.Object.ID(rawValue: "0123456789abcdef0123456789abcdef01234567")!

    @Test func `the settings are green only when main and the tags are protected and both features are on`() {
        let rules = [GitHub.Ruleset.Rule(type: "deletion", ruleset: 1), GitHub.Ruleset.Rule(type: "non_fast_forward", ruleset: 1)]
        let rulesets = [
            GitHub.Ruleset(id: 1, name: "main", target: "branch", enforcement: "active"),
            GitHub.Ruleset(id: 2, name: "tags", target: "tag", enforcement: "evaluate"),
        ]
        let settings = Census.Server.Settings(
            rules: rules,
            rulesets: rulesets,
            reporting: .init(isEnabled: true),
            security: .init(isScanning: false),
            description: "A package."
        )
        #expect(settings == .init(main: true, tags: false, reporting: true, scanning: false))
        let line = settings.line(owner: "invented", name: "a", sha: sha)
        #expect(line.check.state == .red)
        #expect(line.check.detail == "tags are not protected, secret scanning is off")
        let whole = Census.Server.Settings(main: true, tags: true, reporting: true, scanning: true).line(owner: "invented", name: "a", sha: sha)
        #expect(whole.check.state == .green)
        #expect(!Census.Server.Settings(rules: [], rulesets: rulesets, reporting: .init(isEnabled: true), security: nil).main)
    }

    @Test func `secret scanning GitHub does not tell of is not known, and not red`() {
        let rules = [GitHub.Ruleset.Rule(type: "deletion", ruleset: 1), GitHub.Ruleset.Rule(type: "non_fast_forward", ruleset: 1)]
        let rulesets = [GitHub.Ruleset(id: 2, name: "tags", target: "tag", enforcement: "active")]
        let settings = Census.Server.Settings(rules: rules, rulesets: rulesets, reporting: .init(isEnabled: true), security: nil, description: "A package.")
        #expect(settings.scanning == nil)
        let line = settings.line(owner: "invented", name: "a", sha: sha)
        #expect(line.check.state != .red)
        #expect(!line.check.detail.contains("secret scanning is off"))
        #expect(line.check.detail.contains("secret scanning is not known"))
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

    @Test func `each organization's settings have a token of their own`() {
        #expect(Census.Server.Token.variable(of: "rule-codes") == "SETTINGS_TOKEN_RULE_CODES")
        #expect(Census.Server.Token.variable(of: "rule-interfaces") == "SETTINGS_TOKEN_RULE_INTERFACES")
    }

    @Test func `a repository with no description is red`() {
        let rules = [GitHub.Ruleset.Rule(type: "deletion", ruleset: 1), GitHub.Ruleset.Rule(type: "non_fast_forward", ruleset: 1)]
        let rulesets = [GitHub.Ruleset(id: 2, name: "tags", target: "tag", enforcement: "active")]
        for description in [nil, "", "  "] as [String?] {
            let settings = Census.Server.Settings(
                rules: rules, rulesets: rulesets, reporting: .init(isEnabled: true), security: .init(isScanning: true), description: description
            )
            let line = settings.line(owner: "invented", name: "a", sha: sha)
            #expect(line.check.state == .red)
            #expect(line.check.detail == "the repository has no description")
        }
        let described = Census.Server.Settings(
            rules: rules, rulesets: rulesets, reporting: .init(isEnabled: true), security: .init(isScanning: true), description: "A package."
        )
        #expect(described.line(owner: "invented", name: "a", sha: sha).check.state == .green)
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
        #expect(await Census.Server.CLI.Settings.workflow(class: .atom) { _ in .unanswered } == nil)
    }

    @Test func `a repository's class is found by its name in any case`() {
        let placed = Census.Placement(
            repository: .init(owner: "Rule-Forks", name: "A"), visibility: .public, archived: false, statement: .init(class: .fork)
        )
        #expect(Census.Server.CLI.Settings.classes([placed]) == ["rule-forks/a": .fork])
    }

    @Test func `a missing or different ci.yml is red, and one that was not read is not`() {
        func line(_ workflow: Census.Server.Settings.Workflow?) -> Sweep::Sweep.Settings {
            Census.Server.Settings(main: true, tags: true, reporting: true, scanning: true, workflow: workflow).line(owner: "invented", name: "a", sha: sha)
        }
        #expect(line(.standard).check.state == .green)
        #expect(line(nil).check.state == .green)
        #expect(line(.missing).check.state == .red)
        #expect(line(.missing).check.detail == "no ci.yml")
        #expect(line(.differs).check.state == .red)
        #expect(line(.differs).check.detail == "ci.yml differs from the standard one")
        #expect(line(.differs).standing?.ci == "differs")
    }
}

extension `Census.Server.CLI.Settings Tests` {
    /// GitHub as the settings are asked of it and written to it, for repositories that start with nothing set. A
    /// ruleset of the organization holds for every repository.
    actor Hub {
        var rulesets: [String: [GitHub.Ruleset]] = [:]
        var rules: [String: [String]] = [:]
        var reporting: Set<String> = []
        var scanning: Set<String> = []
        var writes: [String] = []
        let refusing: String?

        init(refusing: String? = nil) { self.refusing = refusing }

        func answer(_ request: HTTP.Router.Request) -> HTTP.Router.Response {
            let reference: String = request.target.reference ?? ""
            let path = String(reference.prefix { $0 != "?" })
            let parts: [String] = path.split { $0 == "/" }.map { String($0) }
            let write = request.method != .get
            if write { writes.append("\(request.method) \(path)") }
            if let refusing, write, path.hasSuffix(refusing) {
                return Self.reply(.forbidden, .object([("message", .string("Resource not accessible"))]))
            }
            let owner = parts[1]
            if parts[0] == "orgs" { return ruled(request, at: owner, parts: Array(parts.dropFirst(2))) }
            let name = "\(owner)/\(parts[2])"
            switch parts.dropFirst(3).first {
            case nil:
                if write { scanning.insert(name) }
                return Self.reply(.ok, Self.metadata(owner: owner, name: parts[2], scanning: scanning.contains(name)))

            case "private-vulnerability-reporting":
                if write { reporting.insert(name) }
                return Self.reply(.ok, .object([("enabled", .bool(reporting.contains(name)))]))

            case "rules":
                let held = (rules[name] ?? []) + (rules[owner] ?? [])
                return Self.reply(.ok, .array(held.map { .object([("type", .string($0)), ("ruleset_id", .number(1))]) }))

            case "rulesets":
                return ruled(request, at: name, parts: Array(parts.dropFirst(3)), parent: reference.hasSuffix("=true") ? owner : nil)

            default:
                return Self.reply(.notFound, .object([("message", .string("Not Found"))]))
            }
        }

        func ruled(_ request: HTTP.Router.Request, at place: String, parts: [String], parent: String? = nil) -> HTTP.Router.Response {
            if request.method == .get {
                let held = (rulesets[place] ?? []) + (parent.flatMap { rulesets[$0] } ?? [])
                return Self.reply(
                    .ok,
                    .array(
                        held.map {
                            .object([
                                ("id", .number(Int($0.id))), ("name", .string($0.name)), ("target", .string($0.target)), ("enforcement", .string($0.enforcement)),
                            ])
                        }
                    )
                )
            }
            guard let content = request.content, let draft = try? GitHub.Ruleset.Draft.coder.parse(content.span) else {
                return Self.reply(.badRequest, .object([("message", .string("Bad"))]))
            }
            let id = parts.count > 1 ? UInt64(parts[1]) ?? 0 : UInt64((rulesets[place] ?? []).count + 1)
            rulesets[place, default: []].removeAll { $0.id == id }
            rulesets[place, default: []].append(.init(id: id, name: draft.name, target: draft.target, enforcement: draft.enforcement))
            if draft.target == "branch" { rules[place] = draft.rules }
            return Self.reply(.ok, .object([("id", .number(Int(id)))]))
        }

        func hold(_ ruleset: GitHub.Ruleset, at place: String) { rulesets[place, default: []].append(ruleset) }

        static func reply(_ status: IETF.RFC.`9110`.Status, _ body: JSON) -> HTTP.Router.Response {
            `Census.Server Tests`.answer(status, body)
        }

        static func metadata(owner: String, name: String, scanning: Bool) -> JSON {
            let address = "https://github.com/\(owner)/\(name)"
            var members: [(String, JSON)] = [
                ("id", .number(1)), ("node_id", .string("R_1")), ("name", .string(name)), ("full_name", .string("\(owner)/\(name)")),
                (
                    "owner",
                    .object([
                        ("login", .string(owner)), ("id", .number(2)), ("node_id", .string("O_2")), ("gravatar_id", .string("")), ("type", .string("Organization")),
                        ("avatar_url", .string(address)), ("html_url", .string(address)), ("url", .string(address)), ("site_admin", .bool(false)),
                    ])
                ),
                ("html_url", .string(address)), ("url", .string(address)), ("description", .string("A package.")),
            ]
            for flag in [
                "private", "fork", "archived", "disabled", "is_template", "has_issues", "has_projects", "has_downloads", "has_wiki", "has_pages", "allow_forking",
            ] { members.append((flag, .bool(false))) }
            members += [("visibility", .string("public")), ("default_branch", .string("main")), ("topics", .array([]))]
            for count in ["stargazers_count", "forks_count", "open_issues_count", "watchers_count", "size"] { members.append((count, .number(0))) }
            members += [
                ("created_at", .string("2026-12-01T10:00:00Z")), ("updated_at", .string("2026-12-01T10:00:00Z")),
                ("security_and_analysis", .object([("secret_scanning", .object([("status", .string(scanning ? "enabled" : "disabled"))]))])),
            ]
            return .object(members)
        }
    }

    func read(_ repository: String, applying: inout Census.Server.Settings.Apply?, _ hub: Hub) async -> Sweep::Sweep.Settings? {
        let parts: [String] = repository.split { $0 == "/" }.map { String($0) }
        return await Census.Server.CLI.Settings.line(
            of: .init(owner: parts[0], name: parts[1], sha: sha.description),
            applying: &applying,
            github: GitHub.API(sending: { request in await hub.answer(request) })
        ) { _ in .standard }
    }

    @Test func `apply sets what a repository lacks on the repository, and a second run writes nothing`() async {
        let hub = Hub()
        var none: Census.Server.Settings.Apply?
        let before = await read("rule-works/a", applying: &none, hub)
        #expect(before?.check.state == .red)
        #expect(await hub.writes.isEmpty)

        var applying: Census.Server.Settings.Apply? = .init(organizations: ["rule-codes"])
        let line = await read("rule-works/a", applying: &applying, hub)
        #expect(line?.check.state == .green)
        #expect(line?.check.detail == "main and tags protected, private vulnerability reporting and secret scanning on")
        let writes = await hub.writes
        #expect(
            writes == [
                "POST /repos/rule-works/a/rulesets", "POST /repos/rule-works/a/rulesets",
                "PUT /repos/rule-works/a/private-vulnerability-reporting", "PATCH /repos/rule-works/a",
            ]
        )
        #expect(await read("rule-works/a", applying: &applying, hub)?.check.state == .green)
        #expect(await hub.writes == writes)
    }

    @Test func `apply protects an organization once, with rulesets of its own`() async {
        let hub = Hub()
        var applying: Census.Server.Settings.Apply? = .init(organizations: ["rule-codes"])
        for repository in ["rule-codes/a", "rule-codes/b"] {
            #expect(await read(repository, applying: &applying, hub)?.check.state == .green)
        }
        #expect(await hub.writes.filter { $0.hasSuffix("rulesets") } == ["POST /orgs/rule-codes/rulesets", "POST /orgs/rule-codes/rulesets"])
    }

    @Test func `a ruleset that holds for nothing is replaced, not made twice`() async {
        let hub = Hub()
        await hub.hold(.init(id: 7, name: "Protected main", target: "branch", enforcement: "disabled"), at: "rule-works/a")
        var applying: Census.Server.Settings.Apply? = .init(organizations: [])
        #expect(await read("rule-works/a", applying: &applying, hub)?.check.state == .green)
        #expect(await hub.writes.first == "PUT /repos/rule-works/a/rulesets/7")
    }

    @Test func `a setting GitHub refuses is red and named, and the others are set`() async {
        let hub = Hub(refusing: "/private-vulnerability-reporting")
        var applying: Census.Server.Settings.Apply? = .init(organizations: [])
        let line = await read("rule-works/a", applying: &applying, hub)
        #expect(line?.check.state == .red)
        #expect(line?.check.detail.contains("private vulnerability reporting could not be set") == true)
        #expect(line?.standing?.main == true)
        #expect(line?.standing?.scanning == true)
    }
}
