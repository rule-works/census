#if Store
    import Census
    import Census_Rules

    extension Census.Query.Following {
        // UNFROZEN: A table that holds facts by repository name; which tables there are grows with the census.
        struct Table: Sendable {
            let name: Swift.String
            let holder: Swift.String
            let key: [Swift.String]
            let isSpelled: Swift.Bool

            init(_ name: Swift.String, holder: Swift.String? = nil, key: [Swift.String] = [], isSpelled: Swift.Bool = false) {
                self.name = name
                self.holder = holder ?? name
                self.key = key
                self.isSpelled = isSpelled
            }
        }
    }

    extension Census.Query.Following.Table {
        static let all: [Self] = [
            .init("allocationCounts"),
            .init("allocationGrowth"),
            .init("allocationUncounted"),
            .init("baselineResults", key: ["head", "kind"]),
            .init("checkRequests", key: ["head", "kind"]),
            .init("checks", key: ["head", "kind"]),
            .init("conformanceAnswers", holder: "conformances"),
            .init("conformances"),
            .init("coverageFunctions", holder: "coverages"),
            .init("coverages"),
            .init("harnessResults", key: ["tool"]),
            .init("hiddenCounts"),
            .init("hiddenEntries"),
            .init("hopCounts"),
            .init("layouts", key: ["package", "path", "requirements"], isSpelled: true),
            .init("lint", key: ["head", "tool"]),
            .init("lintRules", key: ["tool"]),
            .init("lintSites", key: ["tool"]),
            .init("loosenings", key: ["commit", "file", "line", "kind"]),
            .init("measured", key: ["kind", "key"]),
            .init("resultDays", key: ["kind", "day"]),
            .init("results", key: ["sweep"]),
            .init("ruleZeros", key: ["rule"]),
            .init("signals", key: ["kind", "signal"]),
            .init("standings"),
            .init("targetLines", key: ["head", "target"]),
            .init("testBodies"),
            .init("testCounts", key: ["head", "rule"]),
            .init("timedMeasures", key: ["head", "platform", "metric", "suite"]),
            .init("unusedSymbols", holder: "unused"),
            .init("unused"),
        ]
    }
#endif
