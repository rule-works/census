import Package
import Tagged

extension Census.Usage {

    struct Symbols: Sendable {
        private var numbers: [String: Symbol] = [:]
        private var texts: [String] = []
        private var holders: [UInt32] = []
        private var free: [Symbol] = []
    }
}

extension Census.Usage.Symbols {
    var count: Int { numbers.count }

    var places: Int { texts.count }

    subscript(_ symbol: Census.Usage.Symbol) -> String { texts[Int(symbol.number)] }

    func find(_ text: String) -> Census.Usage.Symbol? { numbers[text] }

    mutating func hold(_ text: String, for held: inout Set<Census.Usage.Symbol>) -> Census.Usage.Symbol {
        if let known = numbers[text] {
            if held.insert(known).inserted { holders[Int(known.number)] += 1 }
            return known
        }
        let made: Census.Usage.Symbol
        if let place = free.popLast() {
            made = place
            texts[Int(place.number)] = text
            holders[Int(place.number)] = 1
        } else {
            made = .init(number: UInt32(texts.count))
            texts.append(text)
            holders.append(1)
        }
        numbers[text] = made
        held.insert(made)
        return made
    }

    mutating func hold(_ exposed: Census.Revision.Exposed, for held: inout Set<Census.Usage.Symbol>) -> Census.Usage.Unit {
        .init(package: hold(exposed.package.underlying, for: &held), target: hold(exposed.target.underlying, for: &held))
    }

    mutating func release(_ held: some Swift.Sequence<Census.Usage.Symbol>) {
        for symbol in held {
            let place = Int(symbol.number)
            holders[place] -= 1
            guard holders[place] == 0 else { continue }
            numbers[texts[place]] = nil
            texts[place] = ""
            free.append(symbol)
        }
    }
}
