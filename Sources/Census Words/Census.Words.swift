public import Census

extension Census {
    public struct Words: Sendable {
        public let action: Swift.String
        public let after: Swift.String
        public let all: Swift.String
        public let allocationCounts: Swift.String
        public let alsoDeclaredBy: Swift.String
        public let apple: Swift.String
        public let archived: Swift.String
        public let atom: Swift.String
        public let atoms: Swift.String
        public let atomsHold: Swift.String
        public let before: Swift.String
        public let beforeAndAfterGutting: Swift.String
        public let budget: Swift.String
        public let buildSeconds: Swift.String
        public let buildsOnly: Swift.String
        public let burden: Swift.String
        public let byAtom: Swift.String
        // swift-linter:disable:next raw concept
        // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at GitHub.API.Repository.Slug.
        public let byRepository: Swift.String
        public let bytes: Swift.String
        public let call: Swift.String
        public let calls: Swift.String
        public let canChangeExecutor: Swift.String
        public let census: Swift.String
        public let change: Swift.String
        public let check: Swift.String
        public let checks: Swift.String
        public let classLabel: Swift.String
        public let classes: Swift.String
        public let clean: Swift.String
        public let closeMenu: Swift.String
        // swift-linter:disable:next raw concept
        // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Git.Object.ID.
        public let commit: Swift.String
        public let compositions: Swift.String
        public let compositionsHold: Swift.String
        public let conclusion: Swift.String
        public let conformance: Swift.String
        public let conformances: Swift.String
        public let copy: Swift.String
        public let count: Swift.String
        public let counted: Swift.String
        public let coverage: Swift.String
        public let day: Swift.String
        public let declarations: Swift.String
        public let declaredAs: Swift.String
        public let dependency: Swift.String
        public let dependents: Swift.String
        public let dependsOn: Swift.String
        public let depth: Swift.String
        public let depthNote: Swift.String
        public let detail: Swift.String
        public let doesNotApply: Swift.String
        public let embedded: Swift.String
        public let exceptedWithoutAnOpenIssue: Swift.String
        public let exceptions: Swift.String
        public let expected: Swift.String
        public let extensions: Swift.String
        public let extensionsHold: Swift.String
        // swift-linter:disable:next raw concept
        // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Path.
        public let failed: Swift.String
        // swift-linter:disable:next raw concept
        // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Path.
        public let file: Swift.String
        public let files: Swift.String
        public let find: Swift.String
        public let findAPackage: Swift.String
        public let finding: Swift.String
        public let findings: Swift.String
        public let finished: Swift.String
        public let function: Swift.String
        public let functions: Swift.String
        public let green: Swift.String
        public let growth: Swift.String
        public let growthNote: Swift.String
        public let grows: Swift.String
        public let guest: Swift.String
        public let harness: Swift.String
        public let head: Swift.String
        public let heads: Swift.String
        public let held: Swift.String
        public let hidden: Swift.String
        public let hiddenDependencies: Swift.String
        public let hiddenNote: Swift.String
        public let hops: Swift.String
        public let hopsNote: Swift.String
        public let howThePackagesStand: Swift.String
        public let image: Swift.String
        public let inLabel: Swift.String
        public let interface: Swift.String
        public let issue: Swift.String
        public let issueState: Swift.String
        // swift-linter:disable:next raw concept
        // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Package.Product.Name.
        public let itVendsNoLibraryProduct: Swift.String
        public let job: Swift.String
        public let jobs: Swift.String
        public let json: Swift.String
        public let keptByATrait: Swift.String
        public let kindLabel: Swift.String
        public let layout: Swift.String
        public let leafLines: Swift.String
        public let leafTargets: Swift.String
        public let library: Swift.String
        // swift-linter:disable:next raw concept
        // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Version.
        public let libraryAndVersion: Swift.String
        public let licence: Swift.String
        public let line: Swift.String
        public let lines: Swift.String
        public let lint: Swift.String
        public let lintRules: Swift.String
        public let lintTotals: Swift.String
        public let linux: Swift.String
        public let lock: Swift.String
        public let locks: Swift.String
        public let longestTestSeconds: Swift.String
        public let loosenedTests: Swift.String
        public let gaps: Swift.String
        public let factor: Swift.String
        public let load: Swift.String
        public let users: Swift.String
        public let measure: Swift.String
        public let medianTestSeconds: Swift.String
        public let members: Swift.String
        public let menu: Swift.String
        public let message: Swift.String
        public let missing: Swift.String
        public let module: Swift.String
        public let mostUsed: Swift.String
        public let name: Swift.String
        public let named: Swift.String
        public let namesakes: Swift.String
        public let neither: Swift.String
        public let noCheckIsRecordedYet: Swift.String
        public let noExceptionIsHeld: Swift.String
        public let noOtherPackageOfTheCatalogue: Swift.String
        public let noPackageMatches: Swift.String
        public let notCounted: Swift.String
        public let notCountedByReason: Swift.String
        public let notMeasured: Swift.String
        public let notSizedByReason: Swift.String
        public let outcome: Swift.String
        public let passed: Swift.String
        public let requestsNotMeasuredByReason: Swift.String
        public let nothingMeasuredYet: Swift.String
        public let notSignedIn: Swift.String
        public let notes: Swift.String
        public let of: Swift.String
        public let onTheirWay: Swift.String
        public let onTheirWayHold: Swift.String
        public let unclassed: Swift.String
        public let unclassedHold: Swift.String
        public let over: Swift.String
        public let owner: Swift.String
        public let package: Swift.String
        public let packages: Swift.String
        public let part: Swift.String
        public let partial: Swift.String
        public let placement: Swift.String
        public let platform: Swift.String
        public let platformColon: Swift.String
        public let products: Swift.String
        public let property: Swift.String
        public let readAt: Swift.String
        public let beneathNotReady: Swift.String
        public let lastReady: Swift.String
        public let readiness: Swift.String
        public let readme: Swift.String
        public let reads: Swift.String
        public let ready: Swift.String
        public let reason: Swift.String
        public let red: Swift.String
        public let repeatedLowLevelImports: Swift.String
        public let repositories: Swift.String
        public let repositoryLabel: Swift.String
        public let request: Swift.String
        public let requests: Swift.String
        public let requestsNote: Swift.String
        public let resolvedNotBuilt: Swift.String
        public let results: Swift.String
        public let roleItHolds: Swift.String
        public let roles: Swift.String
        public let rootLines: Swift.String
        public let rootTargets: Swift.String
        public let rounds: Swift.String
        public let rule: Swift.String
        public let ruleOrSignal: Swift.String
        public let run: Swift.String
        public let runnerSeconds: Swift.String
        public let runs: Swift.String
        public let sameShape: Swift.String
        public let seconds: Swift.String
        public let settledTypes: Swift.String
        public let severity: Swift.String
        public let shape: Swift.String
        public let shapes: Swift.String
        public let signal: Swift.String
        public let since: Swift.String
        public let sourceOnGithub: Swift.String
        public let standards: Swift.String
        public let standardsHold: Swift.String
        public let startATask: Swift.String
        public let state: Swift.String
        public let status: Swift.String
        public let statusNote: Swift.String
        public let sweep: Swift.String
        public let sweeps: Swift.String
        public let swift: Swift.String
        public let symbol: Swift.String
        public let takes: Swift.String
        public let target: Swift.String
        public let targets: Swift.String
        public let test: Swift.String
        public let testsAfter: Swift.String
        public let testsBefore: Swift.String
        public let testSeconds: Swift.String
        public let tested: Swift.String
        public let tests: Swift.String
        public let thinning: Swift.String
        public let toName: Swift.String
        public let toggleSidebar: Swift.String
        public let tool: Swift.String
        public let topHeavyRepositories: Swift.String
        public let typeLabel: Swift.String
        public let types: Swift.String
        public let unknown: Swift.String
        public let unusedNames: Swift.String
        public let useIt: Swift.String
        public let usedBy: Swift.String
        public let user: Swift.String
        public let verdict: Swift.String
        public let visibility: Swift.String
        public let waitSeconds: Swift.String
        public let whatItIs: Swift.String
        public let whatItIsFor: Swift.String
        public let whereHiddenDependenciesComeIn: Swift.String
        public let who: Swift.String
        public let windows: Swift.String
        public let withoutNeed: Swift.String
        public let word: Swift.String
        public let workList: Swift.String
        public let workListLower: Swift.String
        public let yourMenu: Swift.String
        public let allocationCountsOfTitle: @Sendable (Swift.String) -> Swift.String
        public let burdenOfTitle: @Sendable (Swift.String) -> Swift.String
        public let checksOfTitle: @Sendable (Swift.String) -> Swift.String
        public let comparisonOfTitle: @Sendable (Swift.String) -> Swift.String
        public let conformancesOfTitle: @Sendable (Swift.String) -> Swift.String
        public let coverageOfTitle: @Sendable (Swift.String) -> Swift.String
        public let daysOfTitle: @Sendable (Swift.String) -> Swift.String
        public let findingsOfTitle: @Sendable (Swift.String) -> Swift.String
        public let ruleNotRead: @Sendable (Swift.String) -> Swift.String
        public let ruleAsOf: @Sendable (Swift.String, Swift.String, Swift.String) -> Swift.String
        public let rulePartlyRead: @Sendable (Swift.String, Swift.String, Swift.String) -> Swift.String
        public let harnessOfTitle: @Sendable (Swift.String) -> Swift.String
        public let interfaceOfTitle: @Sendable (Swift.String) -> Swift.String
        public let declarationsHoldingTitle: @Sendable (Swift.String) -> Swift.String
        public let lintOfTitle: @Sendable (Swift.String) -> Swift.String
        public let asOfRun: @Sendable (Swift.String, Swift.String) -> Swift.String
        public let factAsOf: @Sendable (Swift.String, Swift.String, Swift.String) -> Swift.String
        public let lintRuleTitle: @Sendable (Swift.String) -> Swift.String
        public let lintRulesOfTitle: @Sendable (Swift.String) -> Swift.String
        public let locksOfTitle: @Sendable (Swift.String) -> Swift.String
        public let loosenedTestsOfTitle: @Sendable (Swift.String) -> Swift.String
        public let gapsOfTitle: @Sendable (Swift.String) -> Swift.String
        public let namesakesOfTitle: @Sendable (Swift.String) -> Swift.String
        public let placementOfTitle: @Sendable (Swift.String) -> Swift.String
        public let readinessOfTitle: @Sendable (Swift.String) -> Swift.String
        public let resultsOfTitle: @Sendable (Swift.String) -> Swift.String
        public let rolesForTitle: @Sendable (Swift.String) -> Swift.String
        public let settledTypesOfTitle: @Sendable (Swift.String) -> Swift.String
        public let shapesOfTitle: @Sendable (Swift.String) -> Swift.String
        public let sweepTitle: @Sendable (Swift.String) -> Swift.String
        public let thinningOfTitle: @Sendable (Swift.String) -> Swift.String
        public let traitsOfTitle: @Sendable (Swift.String) -> Swift.String
        public let unusedPublicNamesOfTitle: @Sendable (Swift.String) -> Swift.String
        public let workListOfTitle: @Sendable (Swift.String) -> Swift.String
        public let statusItems: @Sendable (Swift.String) -> Swift.String
        public let example: Swift.String
        public let sort: Swift.String
        public let swapItIn: Swift.String
        public let swapHolds: @Sendable (Swift.String) -> Swift.String
        public let replaces: @Sendable (Swift.String) -> Swift.String
        public let usedByCount: @Sendable (Swift.Int) -> Swift.String
        public let seeAll: @Sendable (Swift.Int) -> Swift.String
    }
}
