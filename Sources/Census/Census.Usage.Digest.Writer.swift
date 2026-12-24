import Package
import Tagged

extension Census.Usage.Digest {
    struct Writer {
        var symbols: Census.Usage.Symbols
        var held: Set<Census.Usage.Symbol> = []
        var units: [Census.Usage.Unit] = []
        private var exposed: [Census.Revision.Exposed: Census.Usage.Unit] = [:]
        private var numbers: [Census.Usage.Unit: UInt32] = [:]
        private var paths: [Census.Declaration.Path: Path] = [:]
        private var texts: [Census.Declaration.Path: String] = [:]

        init(symbols: Census.Usage.Symbols) {
            self.symbols = symbols
        }
    }
}

extension Census.Usage.Digest.Writer {

    mutating func symbol(_ text: String) -> Census.Usage.Symbol { symbols.hold(text, for: &held) }

    mutating func unit(_ target: Census.Revision.Exposed) -> Census.Usage.Unit {
        if let known = exposed[target] { return known }
        let made = symbols.hold(target, for: &held)
        exposed[target] = made
        return made
    }

    mutating func number(_ unit: Census.Usage.Unit) -> UInt32 {
        if let known = numbers[unit] { return known }
        let made = UInt32(units.count)
        units.append(unit)
        numbers[unit] = made
        return made
    }

    mutating func text(_ path: Census.Declaration.Path) -> String {
        if let known = texts[path] { return known }
        let made = path.description
        texts[path] = made
        return made
    }

    mutating func path(_ path: Census.Declaration.Path) -> Path {
        if let known = paths[path] { return known }
        var prefixes: [(path: Census.Usage.Symbol, text: String)] = []
        var text = ""
        for component in path.components {
            text += prefixes.isEmpty ? component : "." + component
            prefixes.append((symbol(text), text))
        }
        let made = Path(whole: symbol(text), last: path.components.last.map { symbol($0) }, prefixes: prefixes)
        paths[path] = made
        return made
    }
}
