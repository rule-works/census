#if Store && Rules
    public import Census
    import Git
    import Package
    import Path
    import Tagged
    import Text
    import Time

    extension Census.Laws {
        public struct Fleet: Sendable {
            public let count: Swift.Int
            public let repeats: Swift.Int
            public var editions: [Swift.Int: Swift.Int] = [:]

            public init(_ count: Swift.Int, repeating repeats: Swift.Int = 1) {
                self.count = count
                self.repeats = repeats
            }
        }
    }

    extension Census.Laws.Fleet {

        static let types = ["Error", "Row", "Edge", "Shape", "Holder", "Index", "Reading"]

        static let names = ["make(_:)", "read()", "count", "value", "merge(with:)", "description", "next()", "split", "find(_:)", "close()", "==(_:_:)"]

        static let conformances = ["Sendable", "Hashable", "CustomStringConvertible", "IteratorProtocol", "Kept", "Unknown", "Equatable"]

        public static func name(_ number: Swift.Int) -> Swift.String { "part\(number)" }

        static func space(_ number: Swift.Int) -> Swift.String { "Part\(number)" }

        func taken(by number: Swift.Int) -> [Swift.Int] {
            var chance = Chance(number + 1)
            guard number > 0 else { return [] }
            return Swift.Set((0..<Swift.min(number, 3)).map { _ in chance.below(number) }).sorted()
        }

        func below(_ number: Swift.Int) -> [Swift.Int] {
            var found: Swift.Set<Swift.Int> = []
            var pending = taken(by: number)
            while let next = pending.popLast() { if found.insert(next).inserted { pending += taken(by: next) } }
            return found.sorted()
        }

        func paths(of number: Swift.Int) -> [Census.Declaration.Path] {
            var chance = Chance(1_000 + number * 31 + (editions[number] ?? 0))
            var paths: [Census.Declaration.Path] = [.init([Self.space(number)])]
            for type in Self.types where !chance.one(in: 3) {
                paths.append(.init([Self.space(number), type]))
                if chance.one(in: 3) { paths.append(.init([Self.space(number), type, "Element"])) }
            }
            return paths
        }

        func facts(_ number: Swift.Int) -> (facts: Census.Revision.Facts, resolved: [Census.Reference.Resolved]) {
            let edition = editions[number] ?? 0
            var chance = Chance(50_000 + number * 17 + edition)
            let words = Self.name(number)
            let package = Census.Laws.package(words)
            let main = Package::Package.Target.Name(words)
            let tests = Package::Package.Target.Name("\(words) Tests")
            let file = Path.invented("Sources/\(words)/\(words).swift")
            let paths = paths(of: number)
            var facts = Census.Laws.library(
                number % 13 == 12 ? .fork : taken(by: number).isEmpty ? .atom : .composition,
                words,
                commit: .invented(UInt(edition * 1_000 + number + 1)),
                dependencies: taken(by: number).map { Census.Laws.slug(Self.name($0)) },
                products: [.init(words)],
                targets: [main],
                types: []
            )
            if number % 17 == 16 { facts.failures = [.init(package: package, reason: "the manifest does not evaluate")] }
            facts.uses = []
            facts.members = []
            facts.references = []
            facts.extensions = []
            facts.declarations = paths.map { path in
                .init(
                    package: package,
                    target: main,
                    path: path,
                    kind: path.components.last == "Shape" ? .protocol : chance.one(in: 9) ? .typealias : .struct,
                    associated: path.components.last == "Shape" ? ["Row"] : [],
                    inherits: chance.one(in: 3) ? [Self.conformances[chance.below(Self.conformances.count)]] : [],
                    file: file,
                    line: .init(exactly: chance.below(400) + 1) ?? 1
                )
            }
            for path in paths {
                for name in Self.names where chance.one(in: 3) {
                    let lower = below(number)
                    let passed = lower.isEmpty ? nil : Self.space(lower[chance.below(lower.count)])
                    facts.members.append(
                        .init(
                            package: package,
                            target: main,
                            owner: path,
                            kind: name == "count" || name == "value" ? .var : chance.one(in: 8) ? .`init` : .func,
                            name: chance.one(in: 2) ? name : "\(words)\(chance.below(9))()",
                            access: chance.one(in: 5) ? .private : .public,
                            isStatic: chance.one(in: 2),
                            isStored: name == "value",
                            file: file,
                            line: .init(exactly: chance.below(400) + 1) ?? 1,
                            passes: chance.one(in: 3) ? passed.map { "\($0)|\(Self.names[chance.below(4)])" } ?? "" : ""
                        )
                    )
                }
                if chance.one(in: 5) {
                    facts.extensions.append(
                        .init(package: package, target: main, extended: path, conformances: [Self.conformances[chance.below(Self.conformances.count)]], file: file)
                    )
                }
            }
            var resolved: [Census.Reference.Resolved] = []
            let isRelay = number % 6 == 5
            let deeper = below(number).filter { !taken(by: number).contains($0) }
            for other in isRelay ? Swift.Array(deeper.prefix(1)) : below(number) + [number] {
                let declared = self.paths(of: other)
                for _ in 0..<(isRelay || !chance.one(in: 3) ? 6 : 0) {
                    let type = declared[chance.below(declared.count)]
                    let from = paths[chance.below(paths.count)]
                    let target = chance.one(in: 4) ? tests : main
                    resolved.append(
                        .init(
                            package: package,
                            target: target,
                            from: from,
                            type: type,
                            declaring: .init(package: Census.Laws.package(Self.name(other)), target: .init(Self.name(other)))
                        )
                    )
                    for copy in 0..<repeats {
                        let within: Census.Declaration.Path = copy == 0 ? from : .init(from.components + ["Inner\(copy)"])
                        let label = copy == 0 ? "_" : "label\(copy)"
                        facts.references.append(.init(package: package, target: target, from: within, written: .init(chain: type)))
                        if isRelay { continue }
                        facts.calls.append(
                            .init(
                                package: package,
                                target: target,
                                from: within,
                                name: chance.one(in: 2) ? Self.names[chance.below(Self.names.count)] : "\(Self.name(other))\(chance.below(9))(\(label):)",
                                file: file
                            )
                        )
                    }
                }
                if !isRelay, chance.one(in: 2) { facts.uses.append(.init(package: package, target: main, name: Self.names[chance.below(Self.names.count)])) }
            }
            return (facts, resolved)
        }

        public func reading(at second: Swift.Int) -> Census.Run.Reading {
            let read = (0..<count).map(facts)
            return .init(
                name: "fleet \(second)",
                at: .init(secondsSinceUnixEpoch: 1_795_000_000 + Int64(second)),
                revisions: read.map(\.facts),
                resolved: read.flatMap(\.resolved)
            )
        }
    }
#endif
