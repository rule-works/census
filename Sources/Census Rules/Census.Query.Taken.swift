#if Rules
    import Census
    import Census_SQL
    import ISO_9075_Call_Level_Interface
    import SQL
    import Tagged

    extension Census.Query {
        struct Taken: Sendable {
            let run: Census.Run.ID

            init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Taken: SQL::SQL.Transaction {
        func run(
            _ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.Error) -> (packages: Swift.Set<Swift.String>, out: [Swift.String: Swift.Set<Swift.String>]) {
            let packages = Swift.Set(try Census.Height.packages(of: run).fetch.all(connection, maximum: Census.Bound.run))
            var out: [Swift.String: Swift.Set<Swift.String>] = [:]
            for taken in try Census.Height.remote(in: run).fetch.all(connection, maximum: Census.Bound.run) {
                out[taken.source, default: []].insert(taken.target)
            }
            for taken in try Census.Height.beside(in: run).fetch.all(connection, maximum: Census.Bound.run) {
                guard let target = Self.package(at: taken.target, among: packages) else { continue }
                out[taken.source, default: []].insert(target)
            }
            return (packages, out)
        }
    }

    extension Census.Query.Taken {
        func lower(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Passage.Lower {
            var taken: [Census.Package.ID: Swift.Set<Census.Package.ID>] = [:]
            for (source, targets) in try run(connection).out { taken[.init(source)] = Swift.Set(targets.map { .init($0) }) }
            return .init(taken)
        }

        static func package(at location: Swift.String, among packages: Swift.Set<Swift.String>) -> Swift.String? {
            var rest = location[...]
            while let slash = rest.firstIndex(of: "/") {
                if packages.contains(Swift.String(rest)) { return Swift.String(rest) }
                rest = rest[rest.index(after: slash)...]
            }
            return packages.contains(Swift.String(rest)) ? Swift.String(rest) : nil
        }
    }
#endif
