#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Heights: Sendable {
            public let run: Census.Run.ID

            public init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Heights: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Package.ID: Swift.Int] {
            let packages = Swift.Set(try Census.Height.packages(of: run).fetch.all(connection))
            var out: [Swift.String: Swift.Set<Swift.String>] = [:]
            for taken in try Census.Height.remote(in: run).fetch.all(connection) {
                out[taken.source, default: []].insert(taken.target)
            }
            for taken in try Census.Height.beside(in: run).fetch.all(connection) {
                guard let target = Self.package(at: taken.target, among: packages) else { continue }
                out[taken.source, default: []].insert(target)
            }
            var heights: [Census.Package.ID: Swift.Int] = [:]
            for (package, height) in [Swift.String: Swift.Int](heights: Swift.Array(packages), over: out) {
                heights[Census.Package.ID(package)] = height
            }
            return heights
        }
    }

    extension Census.Query.Heights {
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
