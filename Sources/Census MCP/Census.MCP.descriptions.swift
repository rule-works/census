#if MCP
    public import Census
    import Interface
    public import Model_Context_Protocol_Server
    public import Model_Context_Protocol_Interface

    extension Census.MCP {
        public static let descriptions: [ModelContextProtocol.Server.Tool.Description] = [
            describe(
                Census.Pages.Worklist.self,
                [run, repository],
                "What there is to do in the fleet: each finding with the action of its rule, by package; a finding of copied code (body copy, the passages, shared number) carries instead the action computed for it, under remedy: call or open the lower one, or drop the whole package, and one with no action computed stands apart under uncomputed. A finding shows the verdict stated on it; one that an exception with an open issue holds is apart, under exceptions. A body that only has the same shape as another, writing other text, is no body copy and no work: it is apart, under sameShapes, with what differs. A copy that no repair could end (a protocol-required member on a type of its own, unless the compiler would write it, or bodies compiled for platforms that exclude each other) is apart, under apart. Nor is a body that the packages of an RFC and of one that replaced it both hold, since both packages stay. heights is the height of each package: 0 when it depends on no package of the fleet, otherwise one more than its highest dependency; a nested package of a product, an instance or a host has its own. For one repository also its latest checks, its lint counts, its row of the inventory, and levels: how many findings and exceptions general body, unlinked parts, body copy, repeated passage, shared passage, lower passage and shared number had in each of its last 20 runs. compiled gives, per platform, the milliseconds of CPU time the compiler itself spent on each module in the last sweep that built it."
            ),
            describe(
                Census.Pages.Findings.self,
                [run, ("rule", "One rule; every rule but the three of the use graph when not given, and those three are computed by the census command alone. One of: \(cases(Census.Rule.self)).")],
                "What the fleet rules find, rule by rule, each with the verdict stated on it; a finding of copied code also carries remedy, the action computed from the stored facts. A finding that an exception with an open issue holds is not here but in census_worklist, under exceptions. A body that only has the same shape as another is no finding of body copy: it is apart, under sameShapes, with what differs. A copy that no repair could end (a protocol-required member on a type of its own, unless the compiler would write it, or bodies compiled for platforms that exclude each other) is apart, under apart. Nor is a body that the packages of an RFC and of one that replaced it both hold, since both packages stay. rules says for each rule how many packages it read and how many it could not, with the reason; a rule that read none was not read, and no finding of it says nothing. replaced document and changed document name, for a package that implements an RFC, the later RFCs that replaced or changed it and that the package does not answer: they are information, make no job and turn no check red. Their facts are from the RFC Editor's index, read once a day; at says when it was last read. An answer is stated with census_state, under later. An unreached declaration carries a deletion only where every user is known: a product, a host, a repository that is not public, and a declaration that is not public, each only when no unread repository may use it; in a library others may use a public one asks only for a judgement whether it belongs to the package, a warning with no action."
            ),
            describe(
                Census.Pages.Catalogue.self,
                [
                    ("stated", "One class; every class when not given. One of: \(Census.Repository.Class.libraries.map(\.description).joined(separator: ", "))."),
                    ("name", "Text a library's name holds; every library when not given."),
                ],
                "The fleet's libraries, by class, those that state none (class null) last: each with its class, its depth (0 when it depends on no package of the fleet, otherwise one more than its deepest dependency), the products it vends, the libraries it takes and those that take it. heights gives the same number for every other repository, and for each nested package of a product, an instance or a host apart."
            ),
            describe(
                Census.Pages.Entry.self,
                [("repository", "The library, as owner/name.")],
                "One library of the catalogue: its class, its depth, the products it vends, the libraries it takes and those that take it."
            ),
            describe(
                Census.Pages.Status.self,
                [],
                "How the catalogue's libraries stand at their latest checks, platform by platform, counted by outcome (passed, builds only, does not apply, failed, not measured; a green build or test without a test count or a reason is not measured; apart, the excepted no exception with an open issue excepts), every exception with its issue, and how many items the work list holds."
            ),
            describe(Census.Pages.Runs.self, [], "The runs stored, oldest first."),
            describe(
                Census.Pages.Checks.self,
                [repository, kind, ("state", "Only the repositories whose latest check is in this state; every state when not given. One of: \(cases(Census.Check.State.self)).")],
                "The latest check of each repository on each kind of build: its state and its outcome, one of passed (with how many tests ran and passed), builds-only (with why there is no test to run), does-not-apply (with the ground and its name), failed and not-measured; only the first three pass. Lint, once a repository was at zero findings."
            ),
            describe(Census.Pages.Lint.self, [repository, tool], "The latest count of each lint tool's findings in each repository."),
            describe(
                Census.Pages.Rules.self,
                [repository, tool, ("rule", "One lint rule as its tool names it, such as forwarder; with it, each repository that holds it.")],
                "The latest lint counts by rule: the fleet's totals of each tool, rule and severity, and the counts of one repository or of one rule. census_sites gives where the findings are."
            ),
            describe(
                Census.Pages.Sweeps.self,
                [kind, ("sweep", "One sweep's number: that sweep with its jobs and lint totals."), limit],
                "The sweeps kept, newest first, and the size of census's database; one sweep with its jobs, their times and its lint totals."
            ),
            describe(
                Census.Pages.Plans.self,
                [],
                "The plans of the sweeps that run now, started in the last 8 hours, newest first: each with its kind, its run, when it started, and each part with its repositories."
            ),
            describe(
                Census.Pages.Results.self,
                [needed, kind, limit],
                "Every result of one repository in the newest 10 sweeps of each kind, and its latest result of each kind, newest first: state, reason, tests and test seconds."
            ),
            describe(
                Census.Pages.Counts.self,
                [
                    repository,
                    ("limit", "At most this many rows of each list; \(Census.Allocations.bound) when not given, never more than \(Census.Allocations.most)."),
                    ("after", "Pass over this many rows of each list first."),
                ],
                "The latest allocation count of each repository: each public call counted with its count, what it expects and whether it held, and each declaration not counted with its reason; growth: each public call that takes a collection or a string, the allocations made and bytes allocated at n and at 2n elements, classed constant, linear or more than linear, the calls that grow more than linearly first, and each call that could not be sized with its reason; requests: each request of a server, measured the same way with n and 2n rows in each table of its store, with its budget (the bytes one request may allocate: the memory the instance leaves free, divided by the requests that can run at once), those over it first, and under unmade each request that could not be made with its reason. With it the hop count, and the hidden-dependency count: how many functions read state no parameter gives them, by kind; for one repository also each function where a hidden dependency comes in, with its kinds and lines. Each list holds at most limit rows (\(Census.Allocations.bound) when not given, never more than \(Census.Allocations.most)) after the first after rows; left counts per list what comes after the answer. totals counts all rows, and repositories and reasons sum them by repository and by reason; a list of reasons names the most frequent, and left counts the declarations of the others."
            ),
            describe(
                Census.Pages.Ready.self,
                [repository],
                "Whether each repository is ready for its tag, live: state is ready, not ready or rechecking, at the head the census read last and the exact inputs it has now; missing is its own failed and awaited checks (lint findings, platform checks, validate and allocations; an excepted check without an exception whose issue is open), causes of a reason why an awaited check waits or whose failure a failed one is (own code, or code beneath where a package beneath fails the same build), beneath the packages under it that are not ready, readied when it was last ready, and its exceptions with their issues. For one repository also changes: what changed in its public interface and in the platforms and tools version of its manifest since tag, its latest version tag, or, while tag is null, over the 14 days before its interface was read last, each with whether it breaks a user; empty when nothing did, null when its interface was never read. A new requirement of a protocol counts as an addition."
            ),
            describe(
                Census.Pages.Waits.self,
                [],
                "How many repositories wait for a check, for each cause: own code, code beneath, compiler, machine, check (a new version of it), package from outside, or never measured. A repository with two causes counts under both; a cause nobody waits for is left out. The compiler, machine and check that count now are those of the last whole sweep of each kind, so a change of one for the whole fleet is one line."
            ),
            describe(
                Census.Pages.Harness.self,
                [repository, ("tool", "One tool of the harness: fix, rename or retire; every tool when not given.")],
                "The latest result of the harness in each repository for each tool: whether its change was kept, why, and the findings before and after."
            ),
            describe(
                Census.Pages.Loosenings.self,
                [repository],
                "The test expectations that commits removed or loosened, as the sweeps found them, newest first and at most 100: each with its repository, commit, file, line and kind (expectation, test, suite, disabled, known issue, tolerance, reference), the test, and whether the commit's message names the test or its file."
            ),
            describe(
                Census.Pages.Mentions.self,
                [
                    ("module", "The module that declares the name, such as Thread."),
                    ("name", "The name asked, such as checkIsolated or Executor: one identifier, without labels or qualifiers."),
                    ("limit", "At most this many files; 200 when not given, 1000 at most."),
                    ("after", "How many files to pass over first, as left counted them; none when not given."),
                ],
                "Every file of the fleet that writes a name of a module, from the sweep's own reading of every repository: repository, package, target, file and lines, by repository and file. Ask before a public name is renamed or removed. It reads the repositories that declare the module's target and every repository that depends on one of them, directly or not. It matches the name as written, not what it resolves to: a namesake of another module is listed too, so read the lines. A lowercase name written bare in a file that also binds that name (a parameter or a variable) is left out. declaring names the repositories with the target; unread names the repositories not yet read for their names, whose uses are unknown; left counts the files not listed."
            ),
            describe(
                Census.Pages.Sites.self,
                [
                    needed, tool,
                    ("rule", "One lint rule as its tool names it, such as forwarder; every rule when not given."),
                    ("limit", "At most this many sites; 100 when not given, 200 at most."),
                    ("after", "How many sites to pass over first, as left counted them; none when not given."),
                ],
                "Where the open warnings and errors of one repository are, as the newest linux sweep found them: each with its tool, rule, severity, file inside the repository, line, column and message, ordered by tool, rule, severity, file, line and column; with the head and time they were measured at. At most limit of them (100 when not given, 200 at most) after the first after; left counts the rest. kept gives, per tool, rule and severity, the findings counted beside the sites kept: at most 200 sites are kept per rule and severity, so findings above kept were found and not kept."
            ),
            describe(
                Census.Pages.Traits.self,
                [run, needed],
                "What each manifest of one repository asks of each dependency, and what it has to: the traits it names, the traits behind each product it takes, and the traits it names without need."
            ),
            describe(
                Census.Pages.Burden.self,
                [run, repository],
                "What a library makes its users resolve and build that they do not use, from the manifests of the run as SwiftPM resolves them: per dependency the library's targets and products that take it and the traits behind which every one takes it (none: unconditional); per user the products it takes, the library's traits it has on, the library's dependencies it builds, those it resolves and does not build (unbuilt), every package it resolves only because of those (resolved), and the dependencies a trait it does not enable keeps away (kept). With a repository, its libraries; without, every library some user resolves a package of for nothing or is kept from one."
            ),
            describe(
                Census.Pages.Symbols.self,
                [needed],
                "The public interface of one repository, read from the symbol graph the compiler writes for its own modules at the head given: per module, every public declaration with its kind, its name, its signature and its conformances (each with the conditions under which it holds), and the whole as text. It is the interface on the platform it was read on; code only another platform compiles is not in it."
            ),
            describe(
                Census.Pages.Declarations.self,
                [
                    ("words", "One or more words, separated by spaces, such as \"bearer token\"."),
                    ("limit", "At most this many declarations; 50 when not given."),
                ],
                "The public declarations of the fleet whose name or signature holds every word given, case ignored: each with its repository, module, kind, name and signature, and the repository's class and depth. The lowest package comes first. At most limit of them (50 when not given); left counts the rest. Ask it before you write a function, to find one the fleet already has."
            ),
            describe(
                Census.Pages.Coverage.self,
                [needed],
                "Which functions of one repository's library targets its tests executed, at the head last read: per function its target, file, line and run count, each public declaration absent on the platform it was read on, the lines executed, whether the tests passed, how many functions were skipped because a generator writes their file (a file under a folder named Generated; they are not among the functions), and the state (green, red or excepted) that stands beside the check of kind coverage. From rule codes coverage --json."
            ),
            describe(
                Census.Pages.Conformances.self,
                [needed],
                "Whether Sendable, Equatable and Hashable hold for each public struct and enum of one repository, as another module sees them, at the head last read: each answer declared, inferred, missing, absent or unknown, with its finding (possible and missing, declared and inferred) and the state (green, red or excepted) that stands beside the check of kind conformances. From rule codes conformances --json."
            ),
            describe(
                Census.Pages.Tests.self,
                [needed],
                "What the comparison of one repository's tests with the tests it must have counts (rule-codes/Issues#270), at the newest 20 heads, newest first: J1, each obligation that no test in its own file meets; J2, each test that refers to nothing its source file declares; J3, each value that lacks a snapshot. copies are the rule J4 at the newest head: each test whose body of 40 or more characters is also the body of a test in a package below, directly or not, with every place it stands there. unread are the packages below whose tests were not read, so a copy of theirs is not seen. It counts and gates nothing. From rule codes test --required --json."
            ),
            describe(
                Census.Pages.Comparison.self,
                [needed, ("version", "The upstream version whose baseline is compared; the one the fork matches now when not given.")],
                "What gutting changed in one thin fork: its measures at its baseline, the untouched upstream commit that its placement states for the version it matches now, or for the version asked, beside those at its current head. version is the one compared and baselines lists every one stated, so that an earlier one can still be asked; load, factor and reached are given beside the version matched now alone. builds gives, per platform, the result of the build and its tests on each side, with under unpassed each test that failed or was skipped and why (null where the run named none); a test that before lists as failed fails in the original too and is no gap of the fork on that platform; measures one row per number: Swift files, targets, public types and outside dependencies, lint findings per tool, allocations per public call, functions that can change executor or start a task, and the wall time, CPU time (both in nanoseconds), allocations and score (in millionths) of each benchmark or evaluation. before or after is null where that side was not measured; head is the commit after was measured at. A number that the fork's own check measured has its load (benchmarks, package, or tests, which is weak), its factor (after to before, in thousandths) and reached, the lowest factor measured so far; a count (allocations, instructions) above it is worse than reached. Not found where no baseline of that version is stated."
            ),
            describe(
                Census.Pages.Gaps.self,
                [repository, ("limit", "At most this many gaps; 50 when not given.")],
                "The open speed gaps of the forks, worst first: each count of allocations or instructions in which a fork, at the head its own check last measured, is more than 5% above its untouched original on the same load in the same run. Each gap has its fork, platform, suite (the benchmark, or the test suite), metric, before (the original), after (the fork), factor (after to before, in thousandths), reached (the lowest factor ever measured), load, the rule.codes packages directly beneath the fork with the number of packages that take each, users (the greatest of those numbers), and the run. load is benchmarks (the original's own), package (benchmarks the fork holds) or tests (the original's tests, a weak load). Ranked by factor times users; left counts the gaps not listed."
            ),
            describe(
                Census.Pages.Unused.self,
                [needed],
                "The public names of one repository's library targets and which other repositories of the fleet use each, at the head last read: per symbol its module, kind and word, and the dependents whose sources or tests spell it. A name no dependent spells is unused. A report: it gates nothing. From rule codes unused --json."
            ),
            describe(
                Census.Pages.Days.self,
                [needed, kind],
                "The daily summaries of one repository over the last 90 days, newest first: sweeps, green, red, median and longest test seconds."
            ),
            describe(
                Census.Pages.Thinning.self,
                [run, repository],
                "Top-layer thinning opportunities: top-heavy downstream repositories (leaves, hosts, instances) and low-level framework or low-depth library modules imported repeatedly across downstream repositories. A repository shows the verdict stated on it; one that an exception with an open issue holds is apart, under exceptions."
            ),
            describe(
                Census.Pages.Shapes.self,
                [run, ("repository", "owner/name: only the groups this repository has a type in; every group when not given.")],
                "Groups of public types of different repositories with the same shape under different names: structs whose stored properties have the same types in the same order (two or more, the type's own generic parameters by position), and enums with the same case names. Largest group first. A question, never a verdict. `unread` lists the repositories not yet read for their shapes."
            ),
            describe(
                Census.Pages.Locks.self,
                [run, ("repository", "owner/name: only the locks of this repository; every lock when not given.")],
                "Every stored lock of the fleet as the latest read found it, in sources and in tests: repository, enclosing type, property name, lock type, file and line, and the reason written at its declaration (`// REASON:`) where there is one. A lock is a stored property, also a static or global one, of type Lock, Lock.Spin, Mutex, Async.Mutex, Kernel.Thread.Mutex, Kernel.Thread.Condition, Synchronizer.Blocking and its forms, Thread.Executor.Wait.Condvar, Async.Semaphore made with capacity 1, or a Foundation, Dispatch or OS lock. A list, never a verdict and never a finding. `unread` lists the repositories not yet read for their locks."
            ),
            describe(
                Census.Pages.Namesakes.self,
                [run, ("atom", "owner/name of one atom; every atom when not given.")],
                "Each public nested type whose last name has the concept of an atom that its package does not take, by atom: where an atom may be reused. A question, never a verdict: X.Y may stand beside Y where they differ in meaning."
            ),
            describe(
                Census.Pages.Settled.self,
                [run, ("repository", "owner/name: only this repository's types; every library's when not given.")],
                "Each public struct or enum with cases of a library that is not @frozen and kept its layout (stored properties, or cases) over \(Census.Settled.heads) heads of its repository or more, most heads first, with its layout. A question whether to freeze it, never a verdict. A type with a `// UNFROZEN:` comment before it is meant to change and is not listed."
            ),
            describe(
                Census.Pages.Roles.self,
                [
                    run,
                    (
                        "role",
                        "Words of the role asked, such as lock, json or typed statements: only the libraries whose name or description holds every word, the one named so first; every library when not given."
                    ),
                ],
                "Which package plays a role: each library of the fleet by name, with its class, what it is for (its description), and every other repository that declares a public top-level type of its name. A role has one holder: code reaches the role through that package. `others` is a question, never a verdict."
            ),
            describe(
                Census.Pages.Placement.self,
                [
                    ("owner", "One organization or account; every owner when not given."),
                    ("repository", "owner/name of one repository; every repository when not given."),
                ],
                "census's inventory of each repository, by owner and then by name, the one place a repository's data is kept: its repository (owner/name), visibility, whether it is archived, its description, its depth in the latest run when it is a library the run places, and computed: the class census computes, atom or composition, of a library that states none, and under statement what is stated of it: class (never atom or composition), whether it governs the fleet's work (governs, absent where not stated), readme (its README's family, absent where none is stated), the vendor whose API it is an interface for (vendor), the other software that declares its module (clash), platforms, embeddedTarget, a fork's upstream and the version it matches (matches), the untouched upstream commit of each version it was measured at before gutting (baselines; the one in use is that of matches), its upstream's newest version (latest), how many tests of its upstream its latest test run ran and passed (proof), the accepted differences its README lists, the inputs it still sends to its upstream's engine, so that it is not finished (fallbacks), a fork's tags on its upstream's history (tagged), the organization it belongs in, the layer of a platform package, how its CI runs (ci), its role, its exceptions, the later RFCs it follows or on purpose does not follow, each with its reason (later), and its former names."
            ),
        ]

        static let run = ("run", "The run asked; the latest when not given.")
        static let repository = ("repository", "owner/name of one repository; every repository when not given.")
        static let needed = ("repository", "owner/name of the repository.")
        static let limit = ("limit", "At most this many newest rows (for results: of each kind); every row when not given.")
        static var kind: (Swift.String, Swift.String) { ("kind", "One kind of build; every kind when not given. One of: \(cases(Census.Check.Kind.self)).") }
        static var tool: (Swift.String, Swift.String) { ("tool", "One lint tool; every tool when not given. One of: \(cases(Census.Lint.Tool.self)).") }

        static func cases<Word: Swift.CaseIterable & Swift.CustomStringConvertible>(_ word: Word.Type) -> Swift.String {
            Word.allCases.map(\.description).joined(separator: ", ")
        }

        static func describe<Operation: Interface::Interface.Operation.Declared>(
            _ operation: Operation.Type,
            _ members: [(Swift.String, Swift.String)],
            _ text: Swift.String
        ) -> ModelContextProtocol.Server.Tool.Description {
            ModelContextProtocol.Server.Tool.Description(
                operation,
                prefix: "census",
                environment: .unmodified,
                members: Swift.Dictionary(members, uniquingKeysWith: { first, _ in first }),
                text
            )
        }
    }
#endif
