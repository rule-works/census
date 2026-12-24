extension Int {
    init(counted name: String, in detail: String) {
        let part = detail.split(separator: ", ").first { $0.hasSuffix(" " + name) }
        let digits = part?.dropLast(name.count + 1).split(separator: " ").last
        self = digits.flatMap { Int($0) } ?? 0
    }
}
