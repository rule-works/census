#if Inventory
    public import Census
    public import GitHub_API
    public import JSON
    import Product_Macro
    public import Sweep

    extension Census.Sweep {
        // UNFROZEN: A sweep's output; gains a field for each new check.
        @Memberwise
        public struct Work: Swift.Sendable {
            public var platform: Swift.String
            public var probe: Swift.Bool = false
            public var baseline: Swift.Bool = false
            public var again: Swift.Bool = false
            public var narrow: Swift.Bool = false
            public var partial: Swift.Bool = false
            public var run: Swift.String
            public var started: Swift.String
            public var finished: Swift.String
            public var rule: Swift.String = ""
            public var lintID: Swift.String = ""
            public var plan: JSON
            public var heads: [JSON]
            public var results: [Sweep::Sweep.Result] = []
            public var timings: [Sweep::Sweep.Timing] = []
            public var toolchains: [Sweep::Sweep.Toolchain] = []
            public var jobs: [GitHub.API.Workflow.Run.Job] = []
            public var lint: [Sweep::Sweep.Lint] = []
            public var allocations: [Sweep::Sweep.Allocations] = []
            public var validate: [Sweep::Sweep.Check] = []
            public var hops: [Sweep::Sweep.Hops] = []
            public var hidden: [Sweep::Sweep.Hidden] = []
            public var readme: [Sweep::Sweep.Readme] = []
            public var interface: [Sweep::Sweep.Check] = []
            public var coverage: [Sweep::Sweep.Check] = []
            public var conformances: [Sweep::Sweep.Check] = []
            public var laws: [Sweep::Sweep.Check] = []
            public var settings: [Sweep::Sweep.Settings] = []
            public var expectations: [Sweep::Sweep.Loosening] = []
            public var measures: [Sweep::Sweep.Measures] = []
        }
    }

    extension Census.Sweep.Work {
        public var kind: Swift.String { .init(kind: self) }

        public var outcomes: [Sweep::Sweep.Result] { .init(outcomes: self) }

        public var scope: Swift.String { .init(scope: self) }

        public var apart: Swift.Bool { probe || baseline }

        public var aside: Swift.Bool { apart || again }

        public var tested: [Swift.String] { .init(tested: self) }

        public var lost: [Sweep::Sweep.Result] { .init(lost: self) }

        var reported: [Swift.String: Sweep::Sweep.Result] { .init(reported: self) }

        public var kept: Self {
            var kept = self
            kept.lint = lint.map { result in
                guard case .read(var reading) = result else { return result }
                reading.sites = nil
                return .read(reading)
            }
            return kept
        }

        public var owners: [Swift.String: Swift.String] {
            var owners: [Swift.String: Swift.String] = [:]
            for head in heads where !Swift.String(head["owner"]).isEmpty { owners[Swift.String(head["name"])] = Swift.String(head["owner"]) }
            return owners
        }
    }

    extension Swift.String {
        init(kind work: Census.Sweep.Work) {
            self = work.apart ? "\(work.platform)-\(work.scope)" : work.platform
        }

        public init(scope work: Census.Sweep.Work) {
            self = work.baseline ? "baseline" : work.probe ? "probe" : work.again ? "again" : work.narrow ? "narrow" : "whole"
        }
    }

    extension [Swift.String] {
        public init(tested work: Census.Sweep.Work) {
            let owners = work.owners
            self = Swift.Set((work.plan["parts"].array ?? []).flatMap { ($0["tested"].array ?? []).map { Swift.String($0) } }).map { name in
                owners[name].map { owner in "\(owner)/\(name)" } ?? name
            }.sorted()
        }
    }

    extension [Sweep::Sweep.Result] {
        public init(outcomes work: Census.Sweep.Work) {
            let reported = work.reported
            let owners = work.owners
            var outcomes: [Sweep::Sweep.Result] = []
            for part in work.plan["parts"].array ?? [] {
                let id = Swift.String(part["id"])
                for tested in part["tested"].array ?? [] {
                    let name = Swift.String(tested)
                    let owner = owners[name] ?? ""
                    outcomes.append(
                        reported["\(owner)/\(name)"]
                            ?? .init(name: name, owner: owner, state: .notrun, detail: "its part (\(id)) ended without a result", part: id)
                    )
                }
            }
            self = outcomes.sorted { $0.name < $1.name }
        }

        public init(lost work: Census.Sweep.Work) {
            let owners = work.owners
            let tested = Swift.Set(
                (work.plan["parts"].array ?? []).flatMap { ($0["tested"].array ?? []).map { Swift.String($0) } }.map { name in
                    "\(owners[name] ?? "")/\(name)"
                }
            )
            self = work.reported.filter { !tested.contains($0.key) || $0.key.hasPrefix("/") }.sorted { $0.key < $1.key }.map(\.value)
        }
    }

    extension [Swift.String: Sweep::Sweep.Result] {
        init(reported work: Census.Sweep.Work) {
            self.init(work.results.map { ("\($0.owner)/\($0.name)", $0) }) { _, last in last }
        }
    }
#endif
