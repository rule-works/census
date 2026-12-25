import Cardinal
import Census
import Git
import GitHub_API
import Testing
import Time

@Suite struct `Census.Exception Tests` {
    static let head = Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!
    static let older = Git.Object.ID(rawValue: Swift.String(repeating: "b", count: 40))!
    static let issue = Census.Exception.Issue("invented/alpha#7")!

    static func check(_ kind: Census.Check.Kind, _ state: Census.Check.State, head: Git.Object.ID = head) -> Census.Check {
        .init(
            repository: "invented/alpha",
            head: head,
            kind: kind,
            state: state,
            detail: "",
            tests: state == .green ? 1 : nil,
            passed: state == .green ? 1 : nil,
            run: "",
            at: .init(secondsSinceUnixEpoch: 1)
        )
    }

    static func checks(windows state: Census.Check.State, head: Git.Object.ID = head) -> [Census.Check] {
        Census.Check.Kind.allCases.map { check($0, $0 == .windows ? state : .green, head: head) }
    }

    static func held(_ state: GitHub.API.Issue.State?, kind: Census.Check.Kind = .windows) -> Census.Exception.Held {
        .init(
            repository: "Invented/Alpha",
            exception: .init(kind: kind, issue: issue, who: "cloud-1427", at: .init(secondsSinceUnixEpoch: 1)),
            state: state
        )
    }

    @Test func `an issue is written owner/name#number`() {
        #expect(Self.issue.repository == GitHub.API.Repository.Slug(owner: "invented", name: "alpha"))
        #expect(Self.issue.number.underlying == 7)
        #expect(Self.issue.description == "invented/alpha#7")
        for text in ["invented/alpha", "invented/alpha#", "invented/alpha#0", "invented#7", "invented/alpha#x"] {
            #expect(Census.Exception.Issue(text) == nil)
        }
    }

    @Test(arguments: [Census.Check.State.empty, .offplatform])
    func `a check with nothing to judge or off its platform passes and is not counted as excepted`(state: Census.Check.State) {
        #expect(Census.Check.State.refusal(of: Self.check(.windows, state), exceptions: []) == nil)
        #expect(state.isVerdict)
        let status = Census.Status(packages: 1, checks: Self.checks(windows: state), work: 0)
        let windows = status.platforms.first { $0.kind == .windows }
        #expect(windows?.unexcepted == 0)
        #expect(windows?.doesNotApply == 1)
        #expect(Self.check(.windows, state).ground?.cause == (state == .empty ? .nothingToJudge : .platform))
    }

    @Test func `an excepted check with an exception whose issue is open passes`() {
        let exceptions = [Self.held(.open)]
        #expect(Census.Check.State.refusal(of: Self.check(.windows, .excepted), exceptions: exceptions) == nil)
        let status = Census.Status(packages: 1, checks: Self.checks(windows: .excepted), exceptions: exceptions, work: 0)
        let windows = status.platforms.first { $0.kind == .windows }
        #expect(windows?.doesNotApply == 1)
        #expect(windows?.unexcepted == 0)
        #expect(status.exceptions == exceptions)
        let judged = Self.check(.windows, .excepted).judged(by: exceptions)
        #expect(judged.outcome == .doesNotApply)
        #expect(judged.ground == .init(cause: .exception, name: "invented/alpha#7"))
        #expect(Self.check(.windows, .excepted).judged(by: []).outcome == .notMeasured)
    }

    @Test(arguments: [nil, GitHub.API.Issue.State.closed])
    func `an excepted check without an exception whose issue is open does not pass`(state: GitHub.API.Issue.State?) {
        for exceptions in [[], [Self.held(state)], [Self.held(.open, kind: .linux)]] {
            #expect(Census.Check.State.refusal(of: Self.check(.windows, .excepted), exceptions: exceptions) == "exception without an open issue")
            let status = Census.Status(packages: 1, checks: Self.checks(windows: .excepted), exceptions: exceptions, work: 0)
            #expect(status.platforms.first { $0.kind == .windows }?.unexcepted == 1)
        }
    }

    @Test func `a green build without a test count or a reason does not pass`() {
        func linux(tests: Cardinal? = nil, passed: Cardinal? = nil, untested: Swift.String? = nil) -> Swift.String? {
            let check = Census.Check(
                repository: "invented/alpha",
                head: Self.head,
                kind: .linux,
                state: .green,
                detail: "",
                tests: tests,
                passed: passed,
                untested: untested,
                run: "",
                at: .init(secondsSinceUnixEpoch: 2)
            )
            return Census.Check.State.refusal(of: check, exceptions: [])
        }
        let refused = "not measured: green without a test count or a reason"
        #expect(linux() == refused)
        #expect(linux(tests: 0, passed: 0) == refused)
        #expect(linux(tests: 2, passed: 1) == refused)
        #expect(linux(tests: 2, passed: 2) == nil)
        #expect(linux(untested: "it declares no test target") == nil)
    }
}
