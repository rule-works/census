public import Tagged

extension [Census.RFC] {
    public init(named package: Census.Package.ID) {
        let words = package.underlying.split(separator: "/").last?.lowercased().split(separator: "-") ?? []
        guard let start = words.firstIndex(of: "rfc") else {
            self = []
            return
        }
        self = words[words.index(after: start)...].prefix { $0.allSatisfy { $0.isASCII && $0.isNumber } }
            .compactMap { Int($0) }
            .map(Census.RFC.init(_:))
    }
}
