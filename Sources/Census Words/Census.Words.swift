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
        public let buildSeconds: Swift.String
        public let burden: Swift.String
        public let byAtom: Swift.String
        // swift-linter:disable:next raw concept
        // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at GitHub.Repository.Slug.
        public let byRepository: Swift.String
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
        public let embedded: Swift.String
        public let empty: Swift.String
        public let excepted: Swift.String
        public let exceptedWithoutAnOpenIssue: Swift.String
        public let exceptions: Swift.String
        public let expected: Swift.String
        public let extensions: Swift.String
        public let extensionsHold: Swift.String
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
        public let notChecked: Swift.String
        public let notCounted: Swift.String
        public let notCountedByReason: Swift.String
        public let nothingMeasuredYet: Swift.String
        public let notSignedIn: Swift.String
        public let notes: Swift.String
        public let of: Swift.String
        public let offPlatform: Swift.String
        public let onTheirWay: Swift.String
        public let onTheirWayHold: Swift.String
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
        public let readiness: Swift.String
        public let readme: Swift.String
        public let reads: Swift.String
        public let ready: Swift.String
        public let reason: Swift.String
        public let red: Swift.String
        public let repeatedLowLevelImports: Swift.String
        public let repositories: Swift.String
        public let repositoryLabel: Swift.String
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

        public init(
            action: Swift.String,
            after: Swift.String,
            all: Swift.String,
            allocationCounts: Swift.String,
            alsoDeclaredBy: Swift.String,
            apple: Swift.String,
            archived: Swift.String,
            atom: Swift.String,
            atoms: Swift.String,
            atomsHold: Swift.String,
            before: Swift.String,
            beforeAndAfterGutting: Swift.String,
            buildSeconds: Swift.String,
            burden: Swift.String,
            byAtom: Swift.String,
            // swift-linter:disable:next raw concept
            // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at GitHub.Repository.Slug.
            byRepository: Swift.String,
            call: Swift.String,
            calls: Swift.String,
            canChangeExecutor: Swift.String,
            census: Swift.String,
            change: Swift.String,
            check: Swift.String,
            checks: Swift.String,
            classLabel: Swift.String,
            classes: Swift.String,
            clean: Swift.String,
            closeMenu: Swift.String,
            // swift-linter:disable:next raw concept
            // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Git.Object.ID.
            commit: Swift.String,
            compositions: Swift.String,
            compositionsHold: Swift.String,
            conclusion: Swift.String,
            conformance: Swift.String,
            conformances: Swift.String,
            copy: Swift.String,
            count: Swift.String,
            counted: Swift.String,
            coverage: Swift.String,
            day: Swift.String,
            declarations: Swift.String,
            declaredAs: Swift.String,
            dependency: Swift.String,
            dependents: Swift.String,
            dependsOn: Swift.String,
            depth: Swift.String,
            depthNote: Swift.String,
            detail: Swift.String,
            embedded: Swift.String,
            empty: Swift.String,
            excepted: Swift.String,
            exceptedWithoutAnOpenIssue: Swift.String,
            exceptions: Swift.String,
            expected: Swift.String,
            extensions: Swift.String,
            extensionsHold: Swift.String,
            // swift-linter:disable:next raw concept
            // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Path.
            file: Swift.String,
            files: Swift.String,
            find: Swift.String,
            findAPackage: Swift.String,
            finding: Swift.String,
            findings: Swift.String,
            finished: Swift.String,
            function: Swift.String,
            functions: Swift.String,
            green: Swift.String,
            guest: Swift.String,
            harness: Swift.String,
            head: Swift.String,
            heads: Swift.String,
            held: Swift.String,
            hidden: Swift.String,
            hiddenDependencies: Swift.String,
            hiddenNote: Swift.String,
            hops: Swift.String,
            hopsNote: Swift.String,
            howThePackagesStand: Swift.String,
            image: Swift.String,
            inLabel: Swift.String,
            interface: Swift.String,
            issue: Swift.String,
            issueState: Swift.String,
            // swift-linter:disable:next raw concept
            // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Package.Product.Name.
            itVendsNoLibraryProduct: Swift.String,
            job: Swift.String,
            jobs: Swift.String,
            json: Swift.String,
            keptByATrait: Swift.String,
            kindLabel: Swift.String,
            layout: Swift.String,
            leafLines: Swift.String,
            leafTargets: Swift.String,
            library: Swift.String,
            // swift-linter:disable:next raw concept
            // REASON: a label of the census pages, a word in the page's language, not the value it names; looked at Version.
            libraryAndVersion: Swift.String,
            licence: Swift.String,
            line: Swift.String,
            lines: Swift.String,
            lint: Swift.String,
            lintRules: Swift.String,
            lintTotals: Swift.String,
            linux: Swift.String,
            lock: Swift.String,
            locks: Swift.String,
            longestTestSeconds: Swift.String,
            loosenedTests: Swift.String,
            measure: Swift.String,
            medianTestSeconds: Swift.String,
            members: Swift.String,
            menu: Swift.String,
            message: Swift.String,
            missing: Swift.String,
            module: Swift.String,
            mostUsed: Swift.String,
            name: Swift.String,
            named: Swift.String,
            namesakes: Swift.String,
            neither: Swift.String,
            noCheckIsRecordedYet: Swift.String,
            noExceptionIsHeld: Swift.String,
            noOtherPackageOfTheCatalogue: Swift.String,
            noPackageMatches: Swift.String,
            notChecked: Swift.String,
            notCounted: Swift.String,
            notCountedByReason: Swift.String,
            nothingMeasuredYet: Swift.String,
            notSignedIn: Swift.String,
            notes: Swift.String,
            of: Swift.String,
            offPlatform: Swift.String,
            onTheirWay: Swift.String,
            onTheirWayHold: Swift.String,
            over: Swift.String,
            owner: Swift.String,
            package: Swift.String,
            packages: Swift.String,
            part: Swift.String,
            partial: Swift.String,
            placement: Swift.String,
            platform: Swift.String,
            platformColon: Swift.String,
            products: Swift.String,
            property: Swift.String,
            readAt: Swift.String,
            readiness: Swift.String,
            readme: Swift.String,
            reads: Swift.String,
            ready: Swift.String,
            reason: Swift.String,
            red: Swift.String,
            repeatedLowLevelImports: Swift.String,
            repositories: Swift.String,
            repositoryLabel: Swift.String,
            resolvedNotBuilt: Swift.String,
            results: Swift.String,
            roleItHolds: Swift.String,
            roles: Swift.String,
            rootLines: Swift.String,
            rootTargets: Swift.String,
            rounds: Swift.String,
            rule: Swift.String,
            ruleOrSignal: Swift.String,
            run: Swift.String,
            runnerSeconds: Swift.String,
            runs: Swift.String,
            sameShape: Swift.String,
            seconds: Swift.String,
            settledTypes: Swift.String,
            severity: Swift.String,
            shape: Swift.String,
            shapes: Swift.String,
            signal: Swift.String,
            since: Swift.String,
            sourceOnGithub: Swift.String,
            standards: Swift.String,
            standardsHold: Swift.String,
            startATask: Swift.String,
            state: Swift.String,
            status: Swift.String,
            statusNote: Swift.String,
            sweep: Swift.String,
            sweeps: Swift.String,
            swift: Swift.String,
            symbol: Swift.String,
            takes: Swift.String,
            target: Swift.String,
            targets: Swift.String,
            test: Swift.String,
            testsAfter: Swift.String,
            testsBefore: Swift.String,
            testSeconds: Swift.String,
            tested: Swift.String,
            tests: Swift.String,
            thinning: Swift.String,
            toName: Swift.String,
            toggleSidebar: Swift.String,
            tool: Swift.String,
            topHeavyRepositories: Swift.String,
            typeLabel: Swift.String,
            types: Swift.String,
            unknown: Swift.String,
            unusedNames: Swift.String,
            useIt: Swift.String,
            usedBy: Swift.String,
            user: Swift.String,
            verdict: Swift.String,
            visibility: Swift.String,
            waitSeconds: Swift.String,
            whatItIs: Swift.String,
            whatItIsFor: Swift.String,
            whereHiddenDependenciesComeIn: Swift.String,
            who: Swift.String,
            windows: Swift.String,
            withoutNeed: Swift.String,
            word: Swift.String,
            workList: Swift.String,
            workListLower: Swift.String,
            yourMenu: Swift.String,
            allocationCountsOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            burdenOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            checksOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            comparisonOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            conformancesOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            coverageOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            daysOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            findingsOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            ruleNotRead: @escaping @Sendable (Swift.String) -> Swift.String,
            rulePartlyRead: @escaping @Sendable (Swift.String, Swift.String, Swift.String) -> Swift.String,
            harnessOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            interfaceOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            declarationsHoldingTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            lintOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            asOfRun: @escaping @Sendable (Swift.String, Swift.String) -> Swift.String,
            factAsOf: @escaping @Sendable (Swift.String, Swift.String, Swift.String) -> Swift.String,
            lintRuleTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            lintRulesOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            locksOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            loosenedTestsOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            namesakesOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            placementOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            readinessOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            resultsOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            rolesForTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            settledTypesOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            shapesOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            sweepTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            thinningOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            traitsOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            unusedPublicNamesOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            workListOfTitle: @escaping @Sendable (Swift.String) -> Swift.String,
            statusItems: @escaping @Sendable (Swift.String) -> Swift.String
        ) {
            self.comparisonOfTitle = comparisonOfTitle
            self.testsBefore = testsBefore
            self.testsAfter = testsAfter
            self.platform = platform
            self.of = of
            self.nothingMeasuredYet = nothingMeasuredYet
            self.measure = measure
            self.change = change
            self.beforeAndAfterGutting = beforeAndAfterGutting
            self.action = action
            self.after = after
            self.all = all
            self.allocationCounts = allocationCounts
            self.alsoDeclaredBy = alsoDeclaredBy
            self.apple = apple
            self.archived = archived
            self.atom = atom
            self.atoms = atoms
            self.atomsHold = atomsHold
            self.before = before
            self.buildSeconds = buildSeconds
            self.burden = burden
            self.byAtom = byAtom
            self.byRepository = byRepository
            self.call = call
            self.calls = calls
            self.canChangeExecutor = canChangeExecutor
            self.census = census
            self.check = check
            self.checks = checks
            self.classLabel = classLabel
            self.classes = classes
            self.clean = clean
            self.closeMenu = closeMenu
            self.commit = commit
            self.compositions = compositions
            self.compositionsHold = compositionsHold
            self.conclusion = conclusion
            self.conformance = conformance
            self.conformances = conformances
            self.copy = copy
            self.count = count
            self.counted = counted
            self.coverage = coverage
            self.day = day
            self.declarations = declarations
            self.declaredAs = declaredAs
            self.dependency = dependency
            self.dependents = dependents
            self.dependsOn = dependsOn
            self.depth = depth
            self.depthNote = depthNote
            self.detail = detail
            self.embedded = embedded
            self.empty = empty
            self.excepted = excepted
            self.exceptedWithoutAnOpenIssue = exceptedWithoutAnOpenIssue
            self.exceptions = exceptions
            self.expected = expected
            self.extensions = extensions
            self.extensionsHold = extensionsHold
            self.file = file
            self.files = files
            self.find = find
            self.findAPackage = findAPackage
            self.finding = finding
            self.findings = findings
            self.finished = finished
            self.function = function
            self.functions = functions
            self.green = green
            self.guest = guest
            self.harness = harness
            self.head = head
            self.heads = heads
            self.held = held
            self.hidden = hidden
            self.hiddenDependencies = hiddenDependencies
            self.hiddenNote = hiddenNote
            self.hops = hops
            self.hopsNote = hopsNote
            self.howThePackagesStand = howThePackagesStand
            self.image = image
            self.inLabel = inLabel
            self.interface = interface
            self.issue = issue
            self.issueState = issueState
            self.itVendsNoLibraryProduct = itVendsNoLibraryProduct
            self.job = job
            self.jobs = jobs
            self.json = json
            self.keptByATrait = keptByATrait
            self.kindLabel = kindLabel
            self.layout = layout
            self.leafLines = leafLines
            self.leafTargets = leafTargets
            self.library = library
            self.libraryAndVersion = libraryAndVersion
            self.licence = licence
            self.line = line
            self.lines = lines
            self.lint = lint
            self.lintRules = lintRules
            self.lintTotals = lintTotals
            self.linux = linux
            self.lock = lock
            self.locks = locks
            self.longestTestSeconds = longestTestSeconds
            self.loosenedTests = loosenedTests
            self.medianTestSeconds = medianTestSeconds
            self.members = members
            self.menu = menu
            self.message = message
            self.missing = missing
            self.module = module
            self.mostUsed = mostUsed
            self.name = name
            self.named = named
            self.namesakes = namesakes
            self.neither = neither
            self.noCheckIsRecordedYet = noCheckIsRecordedYet
            self.noExceptionIsHeld = noExceptionIsHeld
            self.noOtherPackageOfTheCatalogue = noOtherPackageOfTheCatalogue
            self.noPackageMatches = noPackageMatches
            self.notChecked = notChecked
            self.notCounted = notCounted
            self.notCountedByReason = notCountedByReason
            self.notSignedIn = notSignedIn
            self.notes = notes
            self.offPlatform = offPlatform
            self.onTheirWay = onTheirWay
            self.onTheirWayHold = onTheirWayHold
            self.over = over
            self.owner = owner
            self.package = package
            self.packages = packages
            self.part = part
            self.partial = partial
            self.placement = placement
            self.platformColon = platformColon
            self.products = products
            self.property = property
            self.readAt = readAt
            self.readiness = readiness
            self.readme = readme
            self.reads = reads
            self.ready = ready
            self.reason = reason
            self.red = red
            self.repeatedLowLevelImports = repeatedLowLevelImports
            self.repositories = repositories
            self.repositoryLabel = repositoryLabel
            self.resolvedNotBuilt = resolvedNotBuilt
            self.results = results
            self.roleItHolds = roleItHolds
            self.roles = roles
            self.rootLines = rootLines
            self.rootTargets = rootTargets
            self.rounds = rounds
            self.rule = rule
            self.ruleOrSignal = ruleOrSignal
            self.run = run
            self.runnerSeconds = runnerSeconds
            self.runs = runs
            self.sameShape = sameShape
            self.seconds = seconds
            self.settledTypes = settledTypes
            self.severity = severity
            self.shape = shape
            self.shapes = shapes
            self.signal = signal
            self.since = since
            self.sourceOnGithub = sourceOnGithub
            self.standards = standards
            self.standardsHold = standardsHold
            self.startATask = startATask
            self.state = state
            self.status = status
            self.statusNote = statusNote
            self.sweep = sweep
            self.sweeps = sweeps
            self.swift = swift
            self.symbol = symbol
            self.takes = takes
            self.target = target
            self.targets = targets
            self.test = test
            self.testSeconds = testSeconds
            self.tested = tested
            self.tests = tests
            self.thinning = thinning
            self.toName = toName
            self.toggleSidebar = toggleSidebar
            self.tool = tool
            self.topHeavyRepositories = topHeavyRepositories
            self.typeLabel = typeLabel
            self.types = types
            self.unknown = unknown
            self.unusedNames = unusedNames
            self.useIt = useIt
            self.usedBy = usedBy
            self.user = user
            self.verdict = verdict
            self.visibility = visibility
            self.waitSeconds = waitSeconds
            self.whatItIs = whatItIs
            self.whatItIsFor = whatItIsFor
            self.whereHiddenDependenciesComeIn = whereHiddenDependenciesComeIn
            self.who = who
            self.windows = windows
            self.withoutNeed = withoutNeed
            self.word = word
            self.workList = workList
            self.workListLower = workListLower
            self.yourMenu = yourMenu
            self.allocationCountsOfTitle = allocationCountsOfTitle
            self.burdenOfTitle = burdenOfTitle
            self.checksOfTitle = checksOfTitle
            self.conformancesOfTitle = conformancesOfTitle
            self.coverageOfTitle = coverageOfTitle
            self.daysOfTitle = daysOfTitle
            self.findingsOfTitle = findingsOfTitle
            self.ruleNotRead = ruleNotRead
            self.rulePartlyRead = rulePartlyRead
            self.harnessOfTitle = harnessOfTitle
            self.interfaceOfTitle = interfaceOfTitle
            self.declarationsHoldingTitle = declarationsHoldingTitle
            self.lintOfTitle = lintOfTitle
            self.asOfRun = asOfRun
            self.factAsOf = factAsOf
            self.lintRuleTitle = lintRuleTitle
            self.lintRulesOfTitle = lintRulesOfTitle
            self.locksOfTitle = locksOfTitle
            self.loosenedTestsOfTitle = loosenedTestsOfTitle
            self.namesakesOfTitle = namesakesOfTitle
            self.placementOfTitle = placementOfTitle
            self.readinessOfTitle = readinessOfTitle
            self.resultsOfTitle = resultsOfTitle
            self.rolesForTitle = rolesForTitle
            self.settledTypesOfTitle = settledTypesOfTitle
            self.shapesOfTitle = shapesOfTitle
            self.sweepTitle = sweepTitle
            self.thinningOfTitle = thinningOfTitle
            self.traitsOfTitle = traitsOfTitle
            self.unusedPublicNamesOfTitle = unusedPublicNamesOfTitle
            self.workListOfTitle = workListOfTitle
            self.statusItems = statusItems
        }
    }
}
