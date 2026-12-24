extension Census.Usage {
    struct Graph: Sendable {
        private(set) var units: [Unit] = []
        private(set) var next: [[Int]] = []
        private var numbers: [Unit: Int] = [:]
        private var seen: [UInt64] = []
        private var seeing: [UInt64] = []
        private var width = 0

        init(units given: some Swift.Sequence<Unit>, edges: [Unit: Set<Unit>]) {
            for unit in given { _ = number(unit) }
            for (source, targets) in edges {
                let place = number(source)
                next[place] = targets.map { number($0) }.sorted()
            }
            width = (units.count + 63) / 64
            seen = .init(repeating: 0, count: units.count * width)
            seeing = seen
            close()
        }
    }
}

extension Census.Usage.Graph {
    static let none = Self(units: [], edges: [:])

    private mutating func number(_ unit: Census.Usage.Unit) -> Int {
        if let known = numbers[unit] { return known }
        let made = units.count
        numbers[unit] = made
        units.append(unit)
        next.append([])
        return made
    }

    private mutating func close() {
        var isClosed = [Bool](repeating: false, count: units.count)
        for root in units.indices {
            var pending = [root]
            while let place = pending.popLast() {
                let (word, bit) = (root * width + place / 64, UInt64(1) << UInt64(place % 64))
                guard seen[word] & bit == 0 else { continue }
                if isClosed[place] {
                    for offset in 0..<width { seen[root * width + offset] |= seen[place * width + offset] }
                } else {
                    seen[word] |= bit
                    pending += next[place]
                }
            }
            isClosed[root] = true
        }
        for source in units.indices {
            for target in Self.places(seen[(source * width)..<((source + 1) * width)]) {
                seeing[target * width + source / 64] |= UInt64(1) << UInt64(source % 64)
            }
        }
    }

    private static func places(_ words: ArraySlice<UInt64>) -> [Int] {
        var places: [Int] = []
        for (offset, word) in words.enumerated() {
            var rest = word
            while rest != 0 {
                places.append(offset * 64 + rest.trailingZeroBitCount)
                rest &= rest - 1
            }
        }
        return places
    }

    func place(of unit: Census.Usage.Unit) -> Int? { numbers[unit] }

    func isSeen(_ target: Int, by user: Int) -> Bool {
        seeing[target * width + user / 64] & (UInt64(1) << UInt64(user % 64)) != 0
    }

    func sees(_ source: Census.Usage.Unit, _ target: Census.Usage.Unit) -> Bool {
        if source == target { return true }
        guard let from = numbers[source], let to = numbers[target] else { return false }
        return isSeen(to, by: from)
    }

    func below(_ unit: Census.Usage.Unit) -> [Census.Usage.Unit] {
        guard let place = numbers[unit] else { return [unit] }
        return Self.places(seen[(place * width)..<((place + 1) * width)]).map { units[$0] }
    }

    func above(_ unit: Census.Usage.Unit) -> [Census.Usage.Unit] {
        guard let place = numbers[unit] else { return [unit] }
        return Self.places(seeing[(place * width)..<((place + 1) * width)]).map { units[$0] }
    }

    func edges(of unit: Census.Usage.Unit) -> Set<Census.Usage.Unit>? {
        numbers[unit].map { Set(next[$0].map { units[$0] }) }
    }
}
