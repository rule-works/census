#if Site
    public import Byte
    public import Census
    public import Census_API
    import Census_HTML
    public import Census_Words
    import Census_Routing
    import Census_Inventory
    import HTML
    import HTML_CSS
    public import HTML_Site
    import JSON
    import Operation
    public import IETF_RFC_9110
    import Tagged

    extension Census {
        // UNFROZEN: The site's settings; gains a field for each new setting.
        public struct Site: Swift.Sendable {
            public let pages: Census.Pages
            public let setting: HTML::HTML.Site.Setting
            public let licence: Census.Catalogue.Licence?
            public let words: Census.Words
            public let examples: @Sendable () async -> [Census.Repository.ID: HTML::HTML.Site.Code]

            public init(
                pages: Census.Pages,
                setting: HTML::HTML.Site.Setting? = nil,
                licence: Census.Catalogue.Licence? = nil,
                words: Census.Words = .english,
                examples: @escaping @Sendable () async -> [Census.Repository.ID: HTML::HTML.Site.Code] = { [:] }
            ) {
                self.examples = examples
                self.pages = pages
                self.setting = setting ?? Census.HTML.setting(words)
                self.words = words
                self.licence = licence
            }
        }
    }

    extension Census.Site {
        public typealias Answer = IETF.RFC.`9110`.Message.Response<[Byte]>

        public func answer<Content>(_ request: IETF.RFC.`9110`.Message.Request<Content>, in setting: HTML.Site.Setting? = nil) async -> Answer? {
            await Self.answer(self, request, in: setting)
        }

        public func written<Content>(_ request: IETF.RFC.`9110`.Message.Request<Content>) async -> Written? {
            await Self.written(self, request)
        }

        static func written<Content>(_ site: Self, _ request: IETF.RFC.`9110`.Message.Request<Content>) async -> Written? {
            guard let asked = Census.Pages.Asked(request), asked.form == .json, case .declarations(let application) = asked.call else { return nil }
            let age = await site.pages.age(asked.call.dated)
            do {
                let matches = try await application.run(on: site.pages)
                return Written(head: Self.dating(Self.answer(.ok, type: "application/json", bytes: []), by: age), chunks: .init(matches))
            } catch {
                return nil
            }
        }

        static func answer<Content>(
            _ site: Self,
            _ request: IETF.RFC.`9110`.Message.Request<Content>,
            in setting: HTML.Site.Setting?
        ) async -> Answer? {
            guard let asked = Census.Pages.Asked(request) else { return nil }
            return await Self.answer(asked, from: site.pages, in: setting ?? site.setting, licence: site.licence, words: site.words, examples: site.examples)
        }

        public static func answer(
            _ asked: Census.Pages.Asked,
            from pages: Census.Pages,
            in setting: HTML.Site.Setting? = nil,
            licence: Census.Catalogue.Licence? = nil,
            words: Census.Words = .english,
            examples: @escaping @Sendable () async -> [Census.Repository.ID: HTML::HTML.Site.Code] = { [:] }
        ) async -> Answer {
            let setting = setting ?? Census.HTML.setting(words)
            let json = asked.form == .json
            let age = await pages.age(asked.call.dated)
            func shown(
                _ copied: @autoclosure () -> JSON,
                title: @autoclosure () -> Swift.String,
                address: Swift.String? = nil,
                content: @autoclosure () -> some HTML.View & Sendable
            ) -> Answer {
                if json { return Self.copy(copied()) }
                return Self.page(in: setting, age: age, words: words, title: title(), copy: address ?? asked.copy, content: content())
            }
            let eliminate = Census.Pages.Call.Eliminator<Answer>(
                worklist: { application in
                    let worklist = try await application.run(on: pages)
                    guard let repository = application.input.repository else {
                        if json { return Self.copy(worklist.json) }
                        return Self.page(
                            in: setting,
                            age: age,
                            words: words,
                            title: words.workList,
                            copy: asked.copy,
                            content: Census.HTML.Worklist(worklist, words: words)
                        )
                    }
                    if json { return Self.copy(worklist.json) }
                    let checks = worklist.checks ?? []
                    let lint = worklist.lint ?? []
                    let placement = worklist.placement
                    let comparison = placement?.statement.baseline == nil ? nil : try await pages.comparison(repository: repository, version: nil)
                    return Self.page(
                        in: setting,
                        age: age,
                        words: words,
                        title: words.workListOfTitle(repository.underlying),
                        copy: asked.copy,
                        content: Census.HTML.Repository(worklist, checks: checks, lint: lint, placement: placement, comparison: comparison, words: words)
                    )
                },
                findings: { application in
                    let findings = try await application.run(on: pages)
                    return shown(
                        findings.json,
                        title: application.input.rule.map { words.findingsOfTitle("\($0)") } ?? words.findings,
                        content: Census.HTML.Findings(findings, words: words)
                    )
                },
                runs: { application in
                    let runs = try await application.run(on: pages)
                    return shown(runs.json, title: words.runs, content: Census.HTML.Runs(runs, words: words))
                },
                checks: { application in
                    let checks = try await application.run(on: pages)
                    return shown(
                        checks.json,
                        title: application.input.repository.map { words.checksOfTitle($0.underlying) } ?? words.checks,
                        content: Census.HTML.Checks(checks, words: words)
                    )
                },
                lint: { application in
                    let lint = try await application.run(on: pages)
                    return shown(
                        lint.json,
                        title: application.input.repository.map { words.lintOfTitle($0.underlying) } ?? words.lint,
                        content: Census.HTML.Lint(lint, words: words)
                    )
                },
                rules: { application in
                    let rules = try await application.run(on: pages)
                    return shown(
                        rules.json,
                        title: application.input.rule.map { words.lintRuleTitle($0) } ?? application.input.repository.map { words.lintRulesOfTitle($0.underlying) } ?? words.lintRules,
                        content: Census.HTML.Rules(rules, words: words)
                    )
                },
                sweeps: { application in
                    let sweeps = try await application.run(on: pages)
                    return shown(
                        sweeps.json,
                        title: application.input.sweep.map { words.sweepTitle("\($0.underlying)") } ?? words.sweeps,
                        content: Census.HTML.Sweeps(sweeps, words: words)
                    )
                },
                plans: { application in
                    Self.copy(try await application.run(on: pages).json)
                },
                harness: { application in
                    let harness = try await application.run(on: pages)
                    return shown(
                        harness.json,
                        title: application.input.repository.map { words.harnessOfTitle($0.underlying) } ?? words.harness,
                        content: Census.HTML.Harness(harness, words: words)
                    )
                },
                loosenings: { application in
                    let loosenings = try await application.run(on: pages)
                    return shown(
                        loosenings.json,
                        title: application.input.repository.map { words.loosenedTestsOfTitle($0.underlying) } ?? words.loosenedTests,
                        content: Census.HTML.Loosenings(loosenings, words: words)
                    )
                },
                sites: { application in
                    Self.copy(try await application.run(on: pages).json)
                },
                mentions: { application in
                    Self.copy(try await application.run(on: pages).json)
                },
                traits: { application in
                    let traits = try await application.run(on: pages)
                    return shown(
                        traits.json,
                        title: words.traitsOfTitle(application.input.repository.underlying),
                        content: Census.HTML.Traits(traits, words: words)
                    )
                },
                burden: { application in
                    let burdens = try await application.run(on: pages)
                    return shown(
                        burdens.json,
                        title: application.input.repository.map { words.burdenOfTitle($0.underlying) } ?? words.burden,
                        content: Census.HTML.Burden(burdens, words: words)
                    )
                },
                counts: { application in
                    let allocations = try await application.run(on: pages)
                    return shown(
                        allocations.json,
                        title: application.input.repository.map { words.allocationCountsOfTitle($0.underlying) } ?? words.allocationCounts,
                        content: Census.HTML.Counts(allocations, words: words)
                    )
                },
                ready: { application in
                    let ready = try await application.run(on: pages)
                    return shown(
                        ready.json,
                        title: application.input.repository.map { words.readinessOfTitle($0.underlying) } ?? words.readiness,
                        content: Census.HTML.Ready(ready, words: words)
                    )
                },
                waits: { application in
                    Self.copy(try await application.run(on: pages).json)
                },
                results: { application in
                    let results = try await application.run(on: pages)
                    return shown(
                        results.json,
                        title: words.resultsOfTitle(application.input.repository.underlying),
                        content: Census.HTML.Results(results, words: words)
                    )
                },
                days: { application in
                    let days = try await application.run(on: pages)
                    return shown(days.json, title: words.daysOfTitle(application.input.repository.underlying), content: Census.HTML.Days(days, words: words))
                },
                catalogue: { application in
                    let catalogue = try await application.run(on: pages)
                    let input = application.input
                    let found = try await Self.found(in: pages)
                    let organizations = Census.HTML.Catalogue.organizations(of: found)
                    if let organization = asked.organization {
                        guard organizations.contains(where: { $0.underlying.lowercased() == organization.underlying.lowercased() })
                        else { throw Census.Absence.notFound }
                        let members = Census.HTML.Catalogue.members(of: found, in: organization, name: input.name)
                        if json { return Self.copy(JSON(placement: members)) }
                        let whole = try await pages.catalogue(stated: nil, name: nil)
                        return Self.page(
                            in: setting,
                            age: age,
                            words: words,
                            title: words.packages,
                            copy: Census.Pages.Page.catalogue(nil, input.name, .init(organization: organization)).copy,
                            tabs: false,
                            content: Census.HTML.Catalogue(
                                whole,
                                of: whole,
                                name: input.name,
                                organizations: organizations,
                                organization: organization,
                                members: members,
                                examples: await examples(),
                                words: words
                            )
                        )
                    }
                    let shown = asked.platform.map { catalogue.filtered(platform: $0) } ?? catalogue
                    if json { return Self.copy(shown.json) }
                    let whole = input.stated == nil && input.name == nil ? catalogue : try await pages.catalogue(stated: nil, name: nil)
                    return Self.page(
                        in: setting,
                        age: age,
                        words: words,
                        title: words.packages,
                        copy: asked.copy,
                        tabs: false,
                        content: Census.HTML.Catalogue(
                            shown,
                            of: whole,
                            class: input.stated,
                            name: input.name,
                            platform: asked.platform,
                            order: asked.order ?? .name,
                            organizations: organizations,
                            examples: await examples(),
                            words: words
                        )
                    )
                },
                entry: { application in
                    let entry = try await application.run(on: pages)
                    if json { return Self.copy(entry.json) }
                    let checks = try await pages.checks(repository: entry.repository, kind: nil, state: nil)
                    let lint = try await pages.lint(repository: entry.repository, tool: nil)
                    let placement = try await Census.Pages.placed(entry.repository, in: pages)
                    return Self.page(
                        in: setting,
                        age: age,
                        words: words,
                        title: entry.name,
                        copy: Census.Pages.Page.entry(entry.repository).copy,
                        tabs: false,
                        content: Census.HTML.Entry(entry, licence: licence, checks: checks, lint: lint, placement: placement, example: await examples()[entry.repository], words: words)
                    )
                },
                status: { application in
                    let status = try await application.run(on: pages)
                    if json { return Self.copy(status.json) }
                    let catalogue = try await pages.catalogue(stated: nil, name: nil)
                    return Self.page(
                        in: setting,
                        age: age,
                        words: words,
                        title: words.status,
                        copy: asked.copy,
                        current: Census.Pages.Page.status.address,
                        content: Census.HTML.Status(status, catalogue: catalogue, words: words)
                    )
                },
                placement: { application in
                    let placement = try await application.run(on: pages)
                    return shown(
                        JSON(placement: placement),
                        title: application.input.owner.map { words.placementOfTitle($0.underlying) } ?? words.placement,
                        content: Census.HTML.Placement(placement, words: words)
                    )
                },
                thinning: { application in
                    let thinning = try await application.run(on: pages)
                    return shown(
                        thinning.json,
                        title: application.input.repository.map { words.thinningOfTitle($0.underlying) } ?? words.thinning,
                        content: Census.HTML.Thinning(thinning, words: words)
                    )
                },
                shapes: { application in
                    let shapes = try await application.run(on: pages)
                    return shown(
                        shapes.json,
                        title: application.input.repository.map { words.shapesOfTitle($0.underlying) } ?? words.shapes,
                        content: Census.HTML.Shapes(shapes, words: words)
                    )
                },
                locks: { application in
                    let locks = try await application.run(on: pages)
                    return shown(
                        locks.json,
                        title: application.input.repository.map { words.locksOfTitle($0.underlying) } ?? words.locks,
                        content: Census.HTML.Locks(locks, words: words)
                    )
                },
                namesakes: { application in
                    let namesakes = try await application.run(on: pages)
                    return shown(
                        namesakes.json,
                        title: application.input.atom.map { words.namesakesOfTitle($0.underlying) } ?? words.namesakes,
                        content: Census.HTML.Namesakes(namesakes, words: words)
                    )
                },
                settled: { application in
                    let settled = try await application.run(on: pages)
                    return shown(
                        settled.json,
                        title: application.input.repository.map { words.settledTypesOfTitle($0.underlying) } ?? words.settledTypes,
                        content: Census.HTML.Settled(settled, words: words)
                    )
                },
                roles: { application in
                    let roles = try await application.run(on: pages)
                    return shown(
                        JSON(roles: roles),
                        title: application.input.role.map { words.rolesForTitle($0) } ?? words.roles,
                        content: Census.HTML.Roles(roles, words: words)
                    )
                },
                symbols: { application in
                    let interface = try await application.run(on: pages)
                    return shown(
                        interface.json,
                        title: words.interfaceOfTitle(interface.repository.underlying),
                        address: Census.Pages.Page.interface(interface.repository).copy,
                        content: Census.HTML.Interface(interface, words: words)
                    )
                },
                declarations: { application in
                    let matches = try await application.run(on: pages)
                    return shown(
                        matches.json,
                        title: words.declarationsHoldingTitle(matches.words.joined(separator: " ")),
                        content: Census.HTML.Declarations(matches, words: words)
                    )
                },
                coverage: { application in
                    let held = try await application.run(on: pages)
                    return shown(
                        held.json,
                        title: words.coverageOfTitle(held.repository.underlying),
                        address: Census.Pages.Page.coverage(held.repository).copy,
                        content: Census.HTML.Coverage(held, words: words)
                    )
                },
                conformances: { application in
                    let held = try await application.run(on: pages)
                    return shown(
                        held.json,
                        title: words.conformancesOfTitle(held.repository.underlying),
                        address: Census.Pages.Page.conformances(held.repository).copy,
                        content: Census.HTML.Conformances(held, words: words)
                    )
                },
                tests: { application in
                    Self.copy(try await application.run(on: pages).json)
                },
                comparison: { application in
                    let held = try await application.run(on: pages)
                    return shown(
                        held.json,
                        title: words.comparisonOfTitle(held.repository.underlying),
                        address: Census.Pages.Page.comparison(held.repository, application.input.version).copy,
                        content: Census.HTML.Comparison(held, words: words)
                    )
                },
                gaps: { application in
                    let held = try await application.run(on: pages)
                    return shown(
                        held.json,
                        title: application.input.repository.map { words.gapsOfTitle($0.underlying) } ?? words.gaps,
                        content: Census.HTML.Gaps(held, words: words)
                    )
                },
                unused: { application in
                    let held = try await application.run(on: pages)
                    return shown(
                        held.json,
                        title: words.unusedPublicNamesOfTitle(held.repository.underlying),
                        address: Census.Pages.Page.unused(held.repository).copy,
                        content: Census.HTML.Unused(held, words: words)
                    )
                }
            )
            do {
                return Self.dating(try await eliminate(asked.call), by: age)
            } catch Census.Absence.notFound {
                return Self.refusal(.notFound, "not held by the census", json: json)
            } catch {
                return Self.refusal(.serviceUnavailable, "the census could not be read just now; try again", json: json)
            }
        }
    }

    extension Census.Site {
        static let caching = "public, max-age=60, stale-while-revalidate=300"

        static func caching(for person: HTML.Site.Person?) -> Swift.String {
            switch person {
            case nil: caching
            case .guest: "private, no-cache"
            case .member: "no-store"
            }
        }

        static func found(in pages: Census.Pages) async throws(Census.Absence) -> [Census.Placement] {
            do throws(Census.Absence) {
                return try await pages.placement(owner: nil, repository: nil).filter(\.isFound)
            } catch .notFound {
                return []
            }
        }

        static func copy(_ json: JSON) -> Answer {
            answer(.ok, type: "application/json", bytes: [Byte](utf8: json.serialize()))
        }

        static func dating(_ answer: Answer, by age: Census.Age?) -> Answer {
            guard answer.status == .ok, let age else { return answer }
            var headers = answer.headers
            headers.append(
                IETF.RFC.`9110`.Field(name: .init(unchecked: "Census-As-Of"), value: IETF.RFC.`9110`.Field.Value(unchecked: age.json.serialize()))
            )
            return Answer(status: answer.status, headers: headers, content: answer.content)
        }

        static func page(
            in setting: HTML.Site.Setting,
            age: Census.Age? = nil,
            words: Census.Words,
            title: Swift.String,
            copy: Swift.String,
            current: Swift.String = Census.Pages.address(catalogue: nil),
            tabs: Swift.Bool = true,
            content: some HTML.View & Sendable
        ) -> Answer {
            let document = Census.HTML.Document(title: title, copy: copy, setting: setting, words: words, current: current, tabs: tabs, age: age, content: content)
            let bytes = Swift.Array(ContiguousArray<Byte>(document, configuration: nil))
            return answer(.ok, type: "text/html; charset=utf-8", bytes: bytes, storing: caching(for: setting.frame.sidebar.person))
        }

        static func refusal(_ status: IETF.RFC.`9110`.Status, _ reason: Swift.String, json: Swift.Bool) -> Answer {
            if json { return answer(status, type: "application/json", bytes: [Byte](utf8: JSON.object([("error", .string(reason))]).serialize())) }
            return answer(status, type: "text/plain; charset=utf-8", bytes: [Byte](utf8: reason))
        }

        static func answer(_ status: IETF.RFC.`9110`.Status, type: Swift.String, bytes: [Byte], storing: Swift.String = caching) -> Answer {
            var headers: IETF.RFC.`9110`.Message.Headers = [
                IETF.RFC.`9110`.Field(name: .contentType, value: IETF.RFC.`9110`.Field.Value(unchecked: type))
            ]
            if status == .ok {
                headers.append(IETF.RFC.`9110`.Field(name: .cacheControl, value: IETF.RFC.`9110`.Field.Value(unchecked: storing)))
            }
            return Answer(status: status, headers: headers, content: bytes)
        }
    }
#endif
