#if Store && Rules
    import Cardinal
    public import Census
    import Census_Rules
    import Census_Store
    import Git
    import GitHub_API
    public import ISO_9075_3
    import Package
    import Package_Manager_Model
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func measures<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            func at(_ seconds: Swift.Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            let store = Census.Store(database)
            let rules = Census.Rules(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            let (kernel, plum, orchard) = (package("kernel"), package("plum"), package("orchard"))
            let server = Census.Package.ID(orchard.underlying + "/orchard-server")
            let parted = Case.plum(.atom).revisions
            let whole = Case.invented(.atom, "plum", takes: [slug("kernel")], types: ["Plum"])
            let product = Self.leafed(parted[2], at: server)
            var general = product
            general.bodies = [.init(package: orchard, target: "Orchard", owner: "Orchard", member: "plain()")]
            let copies = [Self.copying("pear"), Self.copying("quince")]
            func reading(_ number: Swift.UInt, _ facts: [Census.Revision.Facts]) -> Census.Run.Reading {
                .init(name: "measures \(number)", at: at(1_795_000_000 + Swift.Int64(number)), revisions: facts.map { Census.Revision.Facts($0, at: .invented(number)) })
            }
            func red(_ package: Census.Package.ID) async throws(ISO.`9075`.`3`.Error) -> [Swift.String] {
                _ = try await store.standings(at: at(1_795_000_100))
                let missing = try await store.readiness(of: [.init(package.underlying)]).first?.missing ?? ["no answer"]
                return missing.filter { $0.contains(": red, ") }
            }
            func levels(_ package: Census.Package.ID, _ rule: Census.Rule) async throws(ISO.`9075`.`3`.Error) -> [[Cardinal]] {
                try await rules.levels(of: .init(package.underlying)).filter { $0.rule == rule }.map { [$0.findings, $0.exceptions] }
            }

            _ = try await store.ingest(reading(1, [parted[0], whole, product] + copies))
            let work = try await rules.work()
            expect(
                "a package stands one above the highest it takes, and a product's leaf above the product it takes by path",
                [kernel, plum, orchard, server].map { work.heights[$0] },
                [0, 1, 2, 3]
            )
            expect(
                "the catalogue gives the height of each package that is no library's",
                try await rules.catalogue().heights ?? [],
                [.init(package: orchard, height: 2), .init(package: server, height: 3)]
            )
            expect("a repository without a finding is not red", try await red(plum), [])
            expect("a repository never at zero is not red for a finding", try await red(package("pear")), [])

            _ = try await store.ingest(reading(2, [parted[0], parted[1], general] + copies))
            let named = ["unlinked parts: red, \(Case.plumParts)"]
            let found = Census.Finding(rule: .unlinkedParts, package: plum, detail: Case.plumParts)
            expect("a finding after zero is red, and named", try await red(plum), named)
            expect("a general body after zero is found", try await rules.findings(of: [.generalBody]).map(\.package), [orchard])
            expect("a general body after zero is not red", try await red(orchard), [])
            expect("each run keeps its count, the newest first", try await levels(plum, .unlinkedParts), [[1, 0], [0, 0]])
            expect("a general body is counted", try await levels(orchard, .generalBody), [[1, 0], [0, 0]])

            guard let issue = Census.Exception.Issue("stack/plum#3") else { return violations }
            let excepting = Census.Verdict(finding: found, judgement: .exception, issue: issue, who: "law", reason: "until the split")
            _ = try await store.judge([excepting], at: at(10))
            expect("a verdict is read as it was stated", try await rules.verdicts(), [excepting])
            expect("an exception whose issue is not read holds nothing", try await red(plum), named)
            _ = try await store.issues([(issue, .open)], at: at(20))
            expect("an exception whose issue is open makes no repository red", try await red(plum), [])
            let excepted = try await rules.judged(of: [.unlinkedParts])
            expect("an excepted finding stands apart from the findings", excepted.findings, [])
            expect("an excepted finding names its issue", excepted.exceptions.map(\.verdict?.issue), [issue])
            _ = try await store.ingest(reading(3, [parted[0], parted[1], general] + copies))
            expect("an excepted finding is counted apart", try await levels(plum, .unlinkedParts), [[0, 1], [1, 0], [0, 0]])
            _ = try await store.issues([(issue, .closed)], at: at(30))
            expect("an exception ends when its issue is closed: the finding is red again", try await red(plum), named)
            expect("a finding whose exception ended counts again", try await rules.judged(of: [.unlinkedParts]).findings.map(\.detail), [Case.plumParts])

            let repair = Census.Verdict(finding: found, judgement: .splits, job: 7, reason: "three concepts")
            _ = try await store.judge([repair], at: at(40))
            expect("a verdict of repair replaces the exception, and the repository is not red", try await red(plum), [])
            expect("a finding with a verdict of repair counts until it is gone", try await rules.judged(of: [.unlinkedParts]).findings.map(\.verdict), [repair])

            let fig = package("fig")
            let entire = Case.invented(.atom, "fig", takes: [slug("kernel")], types: ["Fig"])
            var apart = entire
            apart.parts = [
                .init(
                    package: fig,
                    target: "Fig",
                    parts: [.init(declarations: ["Fig"], users: [], isTraced: true), .init(declarations: ["Fig.Leaf"], users: [], isTraced: true)]
                )
            ]
            _ = try await store.ingest(carrying: reading(4, [entire]))
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try Census.Query.Outdating(.init(fig.underlying)).run(connection)
            }
            _ = try await store.ingest(carrying: reading(5, [copies[0]]))
            _ = try await store.ingest(carrying: reading(6, [apart]))
            expect("a finding is found in a repository an older reader read last", try await rules.findings(of: [.unlinkedParts]).map(\.package).contains(fig), true)
            expect("a repository only an older reader found nothing in was never at zero", try await red(fig), [])

            let medlar = Census.Package.ID("rule-forks/medlar")
            _ = try await store.ingest(reading(7, [Self.forked("medlar")]))
            _ = try await store.ingest(reading(8, [Self.forked("medlar", copying: true), copies[1]]))
            expect("a body a fork repeats is found", try await rules.findings(of: [.bodyCopy]).map(\.package).contains(medlar), true)
            expect("a body a fork repeats after zero is not red", try await red(medlar), [])

            let (guava, lemon) = (package("guava"), package("lemon"))
            let plain = [Case.invented(.atom, "guava", types: [.init(["Guava"])]), Case.invented(.atom, "lemon", types: [.init(["Lemon"])])]
            _ = try await store.ingest(reading(9, plain))
            _ = try await store.ingest(reading(10, [Self.shaped("guava", "\"Byte\""), Self.shaped("lemon", "\"Tagged\"")] + copies))
            let copied = try await rules.judged(of: [.bodyCopy])
            expect("a copy is a finding, and a body of the same shape is none", Set(copied.findings.map(\.package)), [package("pear"), package("quince")])
            expect("a body of the same shape is listed apart", Set(copied.sameShapes.map(\.package)), [guava, lemon])
            expect("a body of the same shape is listed with what differs", copied.sameShapes.allSatisfy { $0.detail.contains("differs from the first: ") }, true)
            expect("a body of the same shape is not counted", try await levels(guava, .bodyCopy).allSatisfy { $0 == [0, 0] }, true)
            expect("a copy is counted", try await levels(package("pear"), .bodyCopy).first, [1, 0])
            expect("a body of the same shape after zero is not red", try await red(guava), [])

            let (old, new) = (package("ietf-rfc-1"), package("ietf-rfc-2"))
            func sharing(_ run: Swift.UInt) async throws(ISO.`9075`.`3`.Error) -> [Census.Package.ID] {
                _ = try await store.ingest(reading(run, [Self.copying("ietf-rfc-1", in: "First"), Self.copying("ietf-rfc-2", in: "Second")]))
                return try await rules.findings(of: [.bodyCopy]).map(\.package)
            }
            _ = try await store.record(Census.RFC.Index(links: [.init(document: .init(1), relation: .replaced, later: .init(2))], at: at(50)))
            expect("a standard and the one that replaced it are no copies of each other", try await sharing(11), [])
            expect("a standard is not red for a body of the one it replaced", try await red(new), [])
            _ = try await store.record(Census.RFC.Index(links: [.init(document: .init(1), relation: .changed, later: .init(2))], at: at(60)))
            expect("a standard and one that only changed it are copies", try await sharing(12), [old, new])
            expect("a standard that shares a body with one it did not replace is red", try await red(new).count, 1)
            return violations
        }

        static func leafed(_ product: Census.Revision.Facts, at server: Census.Package.ID) -> Census.Revision.Facts {
            var facts = product
            guard let root = facts.packages.first else { return facts }
            let identity = root.id.underlying.split(separator: "/").last.map(Swift.String.init) ?? ""
            facts.packages.append(.init(id: server, name: "orchard-server", isNested: true, tools: root.tools))
            facts.targets.append(.init(package: server, name: "orchard-server", kind: .executable, path: nil))
            facts.dependencies.append(.init(package: server, identity: .init(identity), kind: .path, location: "/invented/cache/" + root.id.underlying, requirement: ""))
            facts.requirements.append(.init(package: server, target: "orchard-server", name: "Orchard", provider: .init(identity)))
            return facts
        }

        static func forked(_ words: Swift.String, copying: Swift.Bool = false) -> Census.Revision.Facts {
            let name = words.prefix(1).uppercased() + words.dropFirst()
            var facts = Census.Revision.Facts.invented(
                organization: "rule-forks",
                name: .init(words),
                class: .fork,
                products: [.init(name)],
                targets: [.init(name)],
                types: [.init([name])]
            )
            if copying {
                facts.members.append(
                    .init(
                        package: .init("rule-forks/" + words),
                        target: .init(name),
                        owner: .init([name]),
                        name: "copied()",
                        hasLogic: true,
                        digest: "d9",
                        file: "Sources/\(name)/\(name).swift"
                    )
                )
            }
            return facts
        }

        static func shaped(_ words: Swift.String, _ text: Swift.String) -> Census.Revision.Facts {
            let name = words.prefix(1).uppercased() + words.dropFirst()
            var facts = Case.invented(.atom, words, types: [.init([name])])
            facts.members.append(
                .init(
                    package: package(words),
                    target: .init(name),
                    owner: .init([name]),
                    name: "shaped()",
                    hasLogic: true,
                    digest: "e7",
                    words: ["=", text],
                    file: "Sources/\(name)/\(name).swift"
                )
            )
            return facts
        }

        static func copying(_ words: Swift.String, in type: Swift.String? = nil) -> Census.Revision.Facts {
            let name = type ?? words.prefix(1).uppercased() + words.dropFirst()
            var facts = Case.invented(.atom, words, targets: [.init(name)], types: [.init([name])])
            facts.members.append(
                .init(package: package(words), target: .init(name), owner: .init([name]), name: "copied()", hasLogic: true, digest: "d9", file: "Sources/\(name)/\(name).swift")
            )
            return facts
        }
    }
#endif
