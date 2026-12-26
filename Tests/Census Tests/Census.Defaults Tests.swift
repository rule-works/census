import Cardinal
import Census
import Git
import GitHub_API
import Package
import Package_Manager_Model
import Path
import Tagged
import Testing
import Text
import Time
import Version

@Suite struct `Census.Defaults Tests` {
    @Test func `Census.Age.Fact states its defaults`() {
        let value = Census.Age.Fact(repository: "invented/alpha", source: .allCases[0], head: Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!, at: .init(secondsSinceUnixEpoch: 0))
        #expect(value.tool == nil)
        #expect(value.kind == nil)
    }

    @Test func `Census.Age.Question states its defaults`() {
        let value = Census.Age.Question()
        #expect(value.run == nil)
        #expect(value.repository == nil)
    }

    @Test func `Census.Age states its defaults`() {
        let value = Census.Age(run: nil)
        #expect(value.facts.isEmpty)
    }

    @Test func `Census.Allocations states its defaults`() {
        let value = Census.Allocations(counts: [], uncounted: [])
        #expect(value.hops.isEmpty)
        #expect(value.hidden.isEmpty)
        #expect(value.entries.isEmpty)
        #expect(value.growth.isEmpty)
        #expect(value.unsized.isEmpty)
        #expect(value.requests.isEmpty)
        #expect(value.unmade.isEmpty)
        #expect(value.totals == .zero)
        #expect(value.repositories.isEmpty)
        #expect(value.reasons.isEmpty)
        #expect(value.unsizedReasons.isEmpty)
        #expect(value.unmadeReasons.isEmpty)
        #expect(value.left == .zero)
    }

    @Test func `Census.Allocations.Totals states its defaults`() {
        #expect(Census.Allocations.Totals().counted == 0)
    }

    @Test func `Census.Allocations.Left states its defaults`() {
        #expect(Census.Allocations.Left().counts == 0)
    }

    @Test func `Census.Body states its defaults`() {
        let value = Census.Body(package: "invented/alpha", target: "Alpha", owner: ["Alpha"], member: "")
        #expect(value.highest == nil)
    }

    @Test func `Census.Comparison.Build states its defaults`() {
        let value = Census.Comparison.Build(platform: .linux)
        #expect(value.before == nil)
        #expect(value.after == nil)
    }

    @Test func `Census.Comparison.Row states its defaults`() {
        let value = Census.Comparison.Row(metric: .files)
        #expect(value.platform == nil)
        #expect(value.suite.isEmpty)
        #expect(value.before == nil)
        #expect(value.after == nil)
        #expect(value.head == nil)
    }

    @Test func `Census.Comparison states its defaults`() {
        let value = Census.Comparison(repository: "invented/alpha", baseline: Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!)
        #expect(value.version == nil)
        #expect(value.baselines.isEmpty)
        #expect(value.head == nil)
        #expect(value.builds.isEmpty)
        #expect(value.measures.isEmpty)
    }

    @Test func `Census.Conformances.Answer states its defaults`() {
        let value = Census.Conformances.Answer(target: "", type: "", conformance: "", state: "")
        #expect(!value.frozen)
        #expect(!value.generic)
        #expect(value.finding.isEmpty)
        #expect(value.message.isEmpty)
    }

    @Test func `Census.Coverage.Function states its defaults`() {
        let value = Census.Coverage.Function(target: "", name: "", state: .allCases[0])
        #expect(value.file == nil)
        #expect(value.line == 0)
        #expect(value.count == 0)
    }

    @Test func `Census.Coverage states its defaults`() {
        let value = Census.Coverage(
            repository: "invented/alpha",
            head: Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!,
            platform: "",
            run: "",
            at: .init(secondsSinceUnixEpoch: 0),
            state: .allCases[0],
            lines: .init(total: 0, executed: 0),
            passed: false,
            functions: []
        )
        #expect(value.generated == 0)
    }

    @Test func `Census.Dependency states its defaults`() {
        let value = Census.Dependency(package: "invented/alpha", identity: "alpha", location: "")
        #expect(value.kind == .url)
        #expect(value.requirement == "branch main")
        #expect(value.traits == ["default"])
        #expect(value.conditions.isEmpty)
    }

    @Test func `Census.Edge states its defaults`() {
        let value = Census.Edge(source: 0, target: 0)
        #expect(!value.gated)
    }

    @Test func `Census.Exception states its defaults`() {
        let value = Census.Exception(kind: .linux, issue: Census.Exception.Issue("invented/alpha#1")!, who: "")
        #expect(value.at == nil)
    }

    @Test func `Census.Finding states its defaults`() {
        let value = Census.Finding(rule: .packageCycle, package: "invented/alpha", detail: "")
        #expect(value.verdict == nil)
    }

    @Test func `Census.Graph states its defaults`() {
        let value = Census.Graph(nodes: [], edges: [], candidates: [])
        #expect(value.uses.isEmpty)
        #expect(value.executions.isEmpty)
    }

    @Test func `Census.Import states its defaults`() {
        let value = Census.Import(package: "invented/alpha", target: "Alpha", module: "")
        #expect(value.access == nil)
        #expect(!value.isExported)
        #expect(value.attributes.isEmpty)
        #expect(value.condition.isEmpty)
        #expect(value.files == 1)
    }

    @Test func `Census.Interface.Symbol states its defaults`() {
        let value = Census.Interface.Symbol(module: "", kind: "", name: "", declaration: "")
        #expect(value.conformances.isEmpty)
    }

    @Test func `Census.Judged states its defaults`() {
        let value = Census.Judged(findings: [])
        #expect(value.exceptions.isEmpty)
    }

    @Test func `Census.Kind states its defaults`() {
        let value = Census.Kind(package: "invented/alpha", parent: "invented/alpha", standing: .allCases[0])
        #expect(value.round == nil)
    }

    @Test func `Census.Lock.Entry states its defaults`() {
        let value = Census.Lock.Entry(repository: "invented/alpha", owner: ["Alpha"], name: "", type: "", file: Git.Path(rawValue: "a.swift")!)
        #expect(!value.isInTests)
        #expect(value.reason.isEmpty)
        #expect(value.line == 1)
    }

    @Test func `Census.Lock states its defaults`() throws {
        let value = Census.Lock(package: "invented/alpha", target: "Alpha", owner: ["Alpha"], name: "", type: "", file: try Path::Path(validating: "a.swift"))
        #expect(value.reason.isEmpty)
        #expect(value.line == 1)
    }

    @Test func `Census.Measure states its defaults`() {
        let value = Census.Measure(
            repository: "invented/alpha",
            head: Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!,
            suite: "",
            metric: .files,
            value: 0,
            run: "",
            at: .init(secondsSinceUnixEpoch: 0)
        )
        #expect(value.platform == nil)
    }

    @Test func `Census.Member.Call states its defaults`() throws {
        let value = Census.Member.Call(package: "invented/alpha", target: "Alpha", name: "", file: try Path::Path(validating: "a.swift"))
        #expect(value.from == [])
        #expect(value.member.isEmpty)
        #expect(value.type.isEmpty)
        #expect(value.count == 1)
    }

    @Test func `Census.Member.Use states its defaults`() {
        let value = Census.Member.Use(package: "invented/alpha", target: "Alpha", name: "")
        #expect(value.count == 1)
    }

    @Test func `Census.Namesake states its defaults`() {
        let value = Census.Namesake(atom: "invented/alpha", repository: "invented/alpha", path: ["Alpha"], kind: .allCases[0])
        #expect(!value.sharesShape)
        #expect(value.verdict == nil)
    }

    @Test func `Census.Package states its defaults`() {
        let value = Census.Package(id: "invented/alpha", name: "alpha", tools: Version.Tools(parsing: "6.4")!)
        #expect(!value.isNested)
    }

    @Test func `Census.Part states its defaults`() {
        let value = Census.Part(declarations: [], users: [])
        #expect(value.isTraced)
    }

    @Test func `Census.Placement states its defaults`() {
        let value = Census.Placement(repository: .init(owner: "invented", name: "alpha"), visibility: .public, archived: false)
        #expect(value.description == nil)
        #expect(value.statement == .init())
        #expect(value.depth == nil)
        #expect(value.computed == nil)
        #expect(value.id == nil)
    }

    @Test func `Census.Product states its defaults`() {
        let value = Census.Product(package: "invented/alpha", name: "Alpha", targets: [])
        #expect(value.kind == .library(.automatic))
    }

    @Test func `Census.Reference.Name states its defaults`() {
        let value = Census.Reference.Name(chain: ["Alpha"])
        #expect(value.module.isEmpty)
    }

    @Test func `Census.Reference.Resolved states its defaults`() {
        let value = Census.Reference.Resolved(package: "invented/alpha", target: "Alpha", type: ["Alpha"], declaring: .init(package: "invented/alpha", target: "Alpha"))
        #expect(value.from == [])
        #expect(value.member.isEmpty)
        #expect(value.position == .body)
        #expect(!value.isAmbiguous)
        #expect(value.count == 1)
    }

    @Test func `Census.Reference.Unresolved states its defaults`() {
        let value = Census.Reference.Unresolved(package: "invented/alpha", target: "Alpha", written: "Alpha")
        #expect(value.count == 1)
    }

    @Test func `Census.Reference states its defaults`() {
        let value = Census.Reference(package: "invented/alpha", target: "Alpha", written: "Alpha")
        #expect(value.from == [])
        #expect(value.member.isEmpty)
        #expect(value.position == .body)
        #expect(!value.isGeneric)
        #expect(value.count == 1)
    }

    @Test func `Census.Repository.Statement.Refusal states its defaults`() {
        let value = Census.Repository.Statement.Refusal()
        #expect(value.unplaced.isEmpty)
        #expect(value.unreadable.isEmpty)
        #expect(value.open.isEmpty)
        #expect(value.computed.isEmpty)
    }

    @Test func `Census.Requirement states its defaults`() {
        let value = Census.Requirement(package: "invented/alpha", target: "Alpha", name: "")
        #expect(value.kind == .product)
        #expect(value.provider == nil)
        #expect(value.platforms.isEmpty)
        #expect(value.traits.isEmpty)
    }

    @Test func `Census.Revision states its defaults`() {
        let value = Census.Revision(repository: .init(id: "invented/alpha", origin: nil, organization: "invented"), commit: Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!)
        #expect(!value.dirty)
    }

    @Test func `Census.Rule.Reading states its defaults`() {
        let value = Census.Rule.Reading(rule: .packageCycle, read: 0)
        #expect(value.unread.isEmpty)
    }

    @Test func `Census.Run.Reading states its defaults`() {
        let value = Census.Run.Reading(name: "", at: .init(secondsSinceUnixEpoch: 0), revisions: [])
        #expect(value.resolved.isEmpty)
        #expect(value.unresolved.isEmpty)
        #expect(!value.apart)
    }

    @Test func `Census.Shape states its defaults`() {
        let value = Census.Shape(kind: .allCases[0], text: "", types: [])
        #expect(value.verdict == nil)
    }

    @Test func `Census.Status.Platform states its defaults`() {
        let value = Census.Status.Platform(kind: .linux, passed: 0, failed: 0, notMeasured: 0)
        #expect(value.buildsOnly == 0)
        #expect(value.doesNotApply == 0)
        #expect(value.unexcepted == 0)
    }

    @Test func `Census.Status states its defaults`() {
        let value = Census.Status(packages: 0, platforms: [], work: 0)
        #expect(value.exceptions.isEmpty)
    }

    @Test func `Census.Sweep.Header states its defaults`() {
        let value = Census.Sweep.Header(kind: .linux, run: "", at: .init(secondsSinceUnixEpoch: 0))
        #expect(value.started == nil)
        #expect(!value.partial)
        #expect(!value.whole)
        #expect(value.rule.isEmpty)
        #expect(value.swift.isEmpty)
        #expect(value.image.isEmpty)
        #expect(value.jobs.isEmpty)
    }

    @Test func `Census.Sweep.Held states its defaults`() {
        let value = Census.Sweep.Held(id: 0, kind: .linux, run: "", started: nil, at: .init(secondsSinceUnixEpoch: 0), partial: false, rule: "", swift: "", image: "", results: 0, green: 0, red: 0)
        #expect(value.ran == nil)
        #expect(value.waited == nil)
        #expect(value.jobs.isEmpty)
        #expect(value.totals.isEmpty)
    }

    @Test func `Census.Sweep.Job states its defaults`() {
        let value = Census.Sweep.Job(name: "")
        #expect(value.part == nil)
        #expect(value.tested == nil)
        #expect(value.members == nil)
        #expect(value.files == nil)
        #expect(value.build == nil)
        #expect(value.test == nil)
        #expect(value.rounds == nil)
        #expect(value.seconds == nil)
        #expect(value.queued == nil)
        #expect(value.started == nil)
        #expect(value.completed == nil)
        #expect(value.conclusion.isEmpty)
    }

    @Test func `Census.Sweep.Recorded states its defaults`() {
        let value = Census.Sweep.Recorded(checks: 0, lint: 0)
        #expect(value.results == 0)
    }

    @Test func `Census.Readiness.Reason states its defaults`() {
        #expect(Census.Readiness.Reason(kind: .head, state: .missing, text: "").causes.isEmpty)
    }

    @Test func `Census.Standing.Setting states its defaults`() {
        let value = Census.Standing.Setting(kind: .linux, compiler: "", machine: "", check: "", run: "", at: .init(secondsSinceUnixEpoch: 0))
        #expect(value.outside.isEmpty)
        #expect(value.apart.isEmpty)
    }

    @Test func `Census.Sweep states its defaults`() {
        let value = Census.Sweep(kind: .linux, run: "", at: .init(secondsSinceUnixEpoch: 0), results: [], lint: [])
        #expect(value.started == nil)
        #expect(!value.partial)
        #expect(!value.whole)
        #expect(value.rule.isEmpty)
        #expect(value.swift.isEmpty)
        #expect(value.image.isEmpty)
        #expect(value.jobs.isEmpty)
        #expect(value.rules.isEmpty)
        #expect(value.sites.isEmpty)
        #expect(value.sited.isEmpty)
        #expect(value.gates.isEmpty)
        #expect(value.counts.isEmpty)
        #expect(value.uncounted.isEmpty)
        #expect(value.hops.isEmpty)
        #expect(value.hidden.isEmpty)
        #expect(value.entries.isEmpty)
        #expect(value.loosenings.isEmpty)
        #expect(value.measures.isEmpty)
        #expect(value.growth.isEmpty)
        #expect(value.unsized.isEmpty)
    }

    @Test func `Census.Tally states its defaults`() {
        let value = Census.Tally()
        #expect(value.revisions == 0)
        #expect(value.packages == 0)
        #expect(value.dependencies == 0)
        #expect(value.products == 0)
        #expect(value.targets == 0)
        #expect(value.declarations == 0)
        #expect(value.traits == 0)
        #expect(value.requirements == 0)
        #expect(value.imports == 0)
        #expect(value.failures == 0)
        #expect(value.written == 0)
        #expect(value.members == 0)
        #expect(value.extensions == 0)
        #expect(value.uses == 0)
        #expect(value.calls == 0)
        #expect(value.references == 0)
        #expect(value.resolved == 0)
    }

    @Test func `Census.Target states its defaults`() {
        let value = Census.Target(package: "invented/alpha", name: "Alpha", path: nil)
        #expect(value.kind == .regular)
        #expect(value.files == 1)
        #expect(value.lines == 1)
        #expect(value.gates.isEmpty)
        #expect(value.reads.isEmpty)
    }

    @Test func `Census.Thinning states its defaults`() {
        let value = Census.Thinning(repositories: [], imports: [])
        #expect(value.exceptions == nil)
    }

    @Test func `Census.Trait states its defaults`() {
        let value = Census.Trait(package: "invented/alpha", name: "")
        #expect(value.enables.isEmpty)
    }

    @Test func `Census.Unused.Symbol states its defaults`() {
        let value = Census.Unused.Symbol(module: "", name: "", kind: "", word: "")
        #expect(value.dependents.isEmpty)
    }

    @Test func `Census.Use states its defaults`() {
        let value = Census.Use(source: 0, target: 0, within: "")
        #expect(value.traits.isEmpty)
        #expect(!value.tested)
        #expect(value.product.isEmpty)
    }

    @Test func `Census.Verdict states its defaults`() {
        let value = Census.Verdict(report: .allCases[0], key: "", judgement: .allCases[0], reason: "")
        #expect(value.job == nil)
        #expect(value.destination == nil)
        #expect(value.issue == nil)
        #expect(value.who == nil)
    }

    @Test func `Census.Worklist.Item states its defaults`() {
        let value = Census.Worklist.Item(source: .allCases[0], package: "invented/alpha", detail: "")
        #expect(value.verdict == nil)
    }

    @Test func `Census.Worklist states its defaults`() {
        let value = Census.Worklist(items: [])
        #expect(value.checks == nil)
        #expect(value.lint == nil)
        #expect(value.placement == nil)
        #expect(value.exceptions == nil)
        #expect(value.heights == nil)
        #expect(value.levels == nil)
        #expect(value.compiled == nil)
    }
}
