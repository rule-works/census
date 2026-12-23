import Product_Macro

extension Census.Unused {
    @Memberwise
    public struct Names: Hashable, Sendable {
        public let all: Set<String>
        public let unused: Set<String>
    }
}

extension Census.Unused.Names {
    public init(_ report: Census.Unused) {
        let all = Set(report.symbols.map(\.word))
        self.init(all: all, unused: all.subtracting(report.symbols.filter { !$0.dependents.isEmpty }.map(\.word)))
    }
}
