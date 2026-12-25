import Census
import Census_Routing
import Census_Test_Support
import Tagged

@testable import Census_Server

extension `Recordings Tests` {
    static let one = #"{"repository":"stack/pair"}"#
    static let other = #"{"repository":"stack/couple"}"#
    static let closed = #"{"repository":"acme/hidden-ledger"}"#
    static let none = #"{"repository":"stack/nowhere"}"#

    static let reading: [(tool: String, arguments: [String])] = [
        ("worklist", ["{}", one, other, closed, none, #"{"run":1}"#, #"{"run":99}"#]),
        ("findings", ["{}", #"{"rule":"general body"}"#, #"{"run":1}"#, #"{"run":99}"#, #"{"rule":"no rule"}"#]),
        ("runs", ["{}"]),
        ("launched", [#"{"repository":"stack/pair"}"#, #"{"repository":"stack/nowhere"}"#, "{}"]),
        ("checks", ["{}", one, #"{"kind":"windows"}"#, #"{"state":"red"}"#, none, #"{"kind":"no kind"}"#]),
        ("lint", ["{}", other, #"{"tool":"swiftlint"}"#]),
        ("rules", ["{}", other, #"{"rule":"forwarder"}"#, #"{"tool":"swift-format"}"#]),
        ("sweeps", ["{}", #"{"kind":"linux"}"#, #"{"sweep":1}"#, #"{"limit":1}"#, #"{"sweep":99}"#]),
        ("plans", ["{}"]),
        ("harness", ["{}", other, #"{"tool":"rename"}"#]),
        ("loosenings", ["{}", other]),
        ("sites", [other, #"{"repository":"stack/couple","rule":"forwarder"}"#, #"{"repository":"stack/couple","limit":1,"after":1}"#, "{}"]),
        ("traits", [#"{"repository":"stack/lamp"}"#, one, none]),
        ("burden", ["{}", #"{"repository":"stack/flame"}"#]),
        ("counts", ["{}", one]),
        ("ready", ["{}", one, other, none]),
        ("waits", ["{}"]),
        ("results", [other, #"{"repository":"stack/couple","kind":"linux","limit":1}"#, none]),
        ("days", [other, #"{"repository":"stack/couple","kind":"linux"}"#]),
        ("catalogue", ["{}", #"{"stated":"atom"}"#, #"{"name":"coup"}"#]),
        ("entry", [one, #"{"repository":"acme/orchard"}"#, none]),
        ("status", ["{}"]),
        ("placement", ["{}", #"{"owner":"stack"}"#, one, #"{"repository":"stack/duo"}"#, none]),
        ("thinning", ["{}", #"{"repository":"acme/orchard"}"#]),
        ("shapes", ["{}", one]),
        ("locks", ["{}", one, closed]),
        ("namesakes", ["{}", #"{"atom":"stack/pair"}"#]),
        ("settled", ["{}", one]),
        ("roles", ["{}", #"{"role":"pair"}"#]),
        ("symbols", [one, none]),
        ("declarations", [#"{"words":"pair"}"#, #"{"words":"swapped","limit":1}"#, #"{"words":"nothing of the kind"}"#]),
        ("coverage", [one, none]),
        ("conformances", [one, none]),
        ("mentions", [#"{"module":"Pair","name":"Pair"}"#, #"{"module":"Pair","name":"Pair","limit":1,"after":1}"#, #"{"module":"Nowhere","name":"Pair"}"#]),
        ("tests", [one, other, #"{"repository":"acme/orchard"}"#, none]),
        ("comparison", [#"{"repository":"stack/lantern"}"#, one]),
        ("gaps", ["{}", #"{"repository":"stack/lantern","limit":1}"#, none]),
        ("unused", [one, none]),
    ]

    static let writing: [(tool: String, calls: [(tool: String, arguments: String)])] = [
        (
            "state",
            [
                (
                    "state",
                    #"{"repositories":[{"repository":"stack/lamp","class":"standard","role":"light","platforms":["linux"]},{"repository":"stack/wick","class":"standard","visibility":"public"}]}"#
                ),
                ("state", #"{"repositories":[{"repository":"stack/lamp","class":"lamp"}]}"#),
                ("placement", #"{"repository":"stack/wick"}"#),
                (
                    "state",
                    #"{"repositories":[{"repository":"stack/couple","readme":"E","vendor":"Couple","platforms":[],"clash":null,"organization":"","exceptions":[]}]}"#
                ),
                ("placement", other),
                ("state", #"{"repositories":[{"repository":"acme/hidden-ledger","names":["ledgerdemain"],"governs":true}]}"#),
                ("placement", closed),
                ("state", #"{"repositories":[{"repository":"acme/hidden-ledger","names":[],"governs":null}]}"#),
                ("placement", closed),
                ("state", #"{"repositories":[{"repository":"stack/couple","names":["pairing"]}]}"#),
                (
                    "state",
                    #"{"repositories":[{"repository":"stack/couple","vendor":null,"exceptions":[{"kind":"linux","issue":"stack/couple#4","who":"Ben"}]}]}"#
                ),
                ("placement", other),
                ("state", #"{"repositories":[{"repository":"stack/lit","formerly":"stack/wick","archived":true}]}"#),
                ("placement", #"{"repository":"stack/lit"}"#),
                ("state", "{}"),
                ("state", #"{"repositories":[]}"#),
                ("state", #"{"repositories":[{"repository":"stack/pair"},{"repository":"pair"}]}"#),
                ("state", #"{"repositories":[{"repository":"stack/pair","formerly":"pair"}]}"#),
                ("state", #"{"repositories":[{"repository":"stack/nowhere","class":"standard"}]}"#),
                ("state", #"{"repositories":[{"repository":"stack/pair","class":"atom"},{"repository":"stack/couple","class":"composition"}]}"#),
            ]
        ),
        (
            "verdict",
            [
                (
                    "verdict",
                    #"{"verdicts":[{"report":"body copy","package":"stack/couple","detail":"Couple: Couple.copied() has the same body as stack/pair","verdict":"removed","reason":"One is enough."}]}"#
                ),
                (
                    "verdict",
                    #"{"verdicts":[{"report":"namesake","repository":"acme/orchard","path":"Orchard.Pair","verdict":"duplicate","reason":"No job."}]}"#
                ),
                (
                    "verdict",
                    #"{"verdicts":[{"report":"namesake","repository":"acme/orchard","path":"Orchard.Pair","verdict":"different","reason":"It grows."},{"report":"shape","kind":"struct","shape":"Int, String","verdict":"duplicate","job":11,"reason":"One pair."}]}"#
                ),
                ("namesakes", "{}"),
                ("shapes", "{}"),
                (
                    "verdict",
                    #"{"verdicts":[{"report":"general body","package":"acme/orchard","detail":"Orchard: Orchard.paired() names at most stack/pair","verdict":"moves","job":12,"destination":"stack/couple","reason":"A couple pairs."},{"report":"body copy","package":"stack/pair","detail":"Pair: Pair.copied() has the same body as stack/couple","verdict":"exception","issue":"stack/couple#3","who":"Ada","reason":"Until the split."},{"report":"thinning","repository":"acme/orchard","verdict":"rule","issue":"stack/pair#5","reason":"It is thin."}]}"#
                ),
                ("findings", #"{"rule":"general body"}"#),
                ("worklist", one),
                ("verdict", "{}"),
                (
                    "verdict",
                    #"{"verdicts":[{"report":"general body","package":"acme/orchard","detail":"Orchard: Orchard.paired() names at most stack/pair","verdict":"stays","reason":"No such verdict."}]}"#
                ),
                (
                    "verdict",
                    #"{"verdicts":[{"report":"general body","package":"acme/orchard","detail":"Orchard: Orchard.paired() names at most stack/pair","verdict":"exception","issue":"three","who":"Ada","reason":"No such issue."}]}"#
                ),
                ("verdict", #"{"verdicts":[{"report":"namesake","repository":"acme/orchard","verdict":"different","reason":"No path."}]}"#),
                ("verdict", #"{"verdicts":[{"report":"shape","kind":"struct","verdict":"different","reason":"No shape."}]}"#),
                ("verdict", #"{"verdicts":[{"report":"thinning","verdict":"splits","reason":"No repository."}]}"#),
                ("verdict", #"{"verdicts":[{"report":"general body","package":"acme/orchard","verdict":"splits","reason":"No detail."}]}"#),
                ("verdict", #"{"verdicts":[{"report":"nothing","verdict":"splits","reason":"No such report."}]}"#),
                (
                    "verdict",
                    #"{"verdicts":[{"report":"general body","package":"acme/orchard","detail":"Orchard: Orchard.paired() names at most stack/pair","verdict":"moves","reason":"No destination."}]}"#
                ),
                ("verdict", #"{"verdicts":[{"report":"general body","package":"acme/orchard","detail":"Orchard: Orchard.paired() names at most stack/pair","verdict":"splits"}]}"#),
            ]
        ),
    ]

    static let refused = [
        "/repositories/nothing", "/repositories/checks.json?repository=stack%2Fnowhere", "/repositories/checks.json?kind=none", "/packages/stack/nowhere",
        "/packages/stack/nowhere.json", "/packages/acme/hidden-ledger", "/repositories/coverage.json?repository=acme%2Fhidden-ledger", "/repositories/findings.json?run=0",
    ]

    static func recorded(_ page: Census.Pages.Page) -> (name: String, next: Census.Pages.Page?) {
        let (pair, couple) = (Instance.pair, Instance.couple)
        return switch page {
        case .worklist: ("worklist", .repository(couple, nil))
        case .repository(couple, _): ("repository couple", .repository(pair, nil))
        case .repository: ("repository pair", .findings(nil, nil))
        case .findings(_, nil): ("findings", .findings(nil, .generalBody))
        case .findings: ("findings general body", .runs)
        case .runs: ("runs", .checks(nil, nil, nil))
        case .checks: ("checks", .lint(nil, nil))
        case .lint: ("lint", .rules(nil, nil, nil))
        case .rules(nil, _, _): ("rules", .rules(couple, nil, nil))
        case .rules: ("rules couple", .sweeps(nil, nil, nil))
        case .sweeps(_, nil, _): ("sweeps", .sweeps(nil, 1, nil))
        case .sweeps: ("sweeps one", .harness(nil, nil))
        case .harness: ("harness", .loosenings(nil))
        case .loosenings: ("loosenings", .traits("stack/lamp", nil))
        case .traits: ("traits", .burden(nil, nil))
        case .burden: ("burden", .counts(nil))
        case .counts(nil): ("counts", .counts(pair))
        case .counts: ("counts pair", .ready(nil))
        case .ready: ("ready", .results(couple, nil, nil))
        case .results: ("results", .days(couple, nil))
        case .days: ("days", .placement(nil))
        case .placement: ("placement", .thinning(nil, nil))
        case .thinning: ("thinning", .shapes(nil, nil))
        case .shapes: ("shapes", .locks(nil, nil))
        case .locks: ("locks", .namesakes(nil, nil))
        case .namesakes: ("namesakes", .settled(nil, nil))
        case .settled: ("settled", .roles(nil, nil))
        case .roles: ("roles", .catalogue(nil, nil, .init()))
        case .catalogue(nil, _, _): ("catalogue", .catalogue(.atom, nil, .init(organization: "stack", platform: .linux)))
        case .catalogue: ("catalogue atoms", .entry(pair))
        case .entry(pair): ("entry pair", .entry(couple))
        case .entry: ("entry couple", .status)
        case .status: ("status", .interface(pair))
        case .interface: ("interface", .declarations("pair", nil))
        case .declarations: ("declarations", .coverage(pair))
        case .coverage: ("coverage", .conformances(pair))
        case .conformances: ("conformances", .comparison(Instance.lantern, nil))
        case .comparison: ("comparison", .gaps(nil, nil))
        case .gaps: ("gaps", .unused(pair))
        case .unused: ("unused", nil)
        }
    }

    static func recorded(_ command: Census.Server.CLI) -> (name: String, calls: [[String]], next: Census.Server.CLI?) {
        let asked = [["--database", "DATABASE"], ["--database", "DATABASE", "--run", "1"], ["--database", "DATABASE", "--run", "99"], ["--database", "DATABASE", "--run=-1"], []]
        return switch command {
        case .findings: ("findings", asked, .worklist(.init()))
        case .worklist: ("worklist", asked, .kinds(.init()))
        case .kinds: ("kinds", asked, .burden(.init()))
        case .burden: ("burden", asked, .namesakes(.init()))
        case .namesakes: ("namesakes", asked, .roles(.init()))
        case .roles: ("roles", asked, .shapes(.init()))
        case .shapes: ("shapes", asked, .runs(.init()))
        case .runs: ("runs", [asked[0], ["--unknown"], []], .comparison(.init()))
        case .comparison: ("comparison", [asked[0] + ["--repository", "stack/lantern"], asked[0] + ["--repository", "stack/pair"], asked[0]], .tally(.init()))
        case .tally: ("tally", [asked[0], []], .fetch(.init()))
        case .fetch: ("fetch", [], .ingest(.init()))
        case .ingest: ("ingest", [], .read(.init()))
        case .read: ("read", [], .moved(.init()))
        case .moved: ("moved", [], .again(.init()))
        case .again: ("again", [], .interface(.init()))
        case .interface: ("interface", [], .report(.init()))
        case .report: ("report", [], .record(.init()))
        case .record: ("record", [], .post(.init()))
        case .post: ("post", [], .place(.init()))
        case .place: ("place", [], .latest(.init()))
        case .latest: ("latest", [], .fork(.init()))
        case .fork: ("fork", [], .settings(.init()))
        case .settings: ("settings", [], .trial(.init()))
        case .trial: ("trial", [], .launch(.init()))
        case .launch: ("launch", [asked[0] + ["--repository", "stack/unknown"], asked[0] + ["--repository", "unknown"], []], .controls(.init()))
        case .controls: ("controls", [], nil)
        }
    }
}
