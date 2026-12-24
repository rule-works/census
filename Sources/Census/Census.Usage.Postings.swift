extension Census.Usage {
    struct Postings<Element: Sendable>: Sendable {
        private var starts: [Int]
        private var elements: [Element]

        init(places: Int, empty: Element, _ each: (_ give: (Symbol, Element) -> Void) -> Void) {
            var starts = [Int](repeating: 0, count: places + 1)
            each { symbol, _ in starts[Int(symbol.number) + 1] += 1 }
            for place in 0..<places { starts[place + 1] += starts[place] }
            var next = starts
            var elements = [Element](repeating: empty, count: starts[places])
            each { symbol, element in
                elements[next[Int(symbol.number)]] = element
                next[Int(symbol.number)] += 1
            }
            self.starts = starts
            self.elements = elements
        }

        subscript(_ symbol: Symbol) -> ArraySlice<Element> { elements[starts[Int(symbol.number)]..<starts[Int(symbol.number) + 1]] }
    }
}
