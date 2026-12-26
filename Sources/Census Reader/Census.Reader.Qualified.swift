#if Reader
    internal import Census

    extension Census.Reader {
        struct Qualified: Hashable, Sendable {
            var module: Swift.String
            var name: Swift.String
            var from: [Swift.String] = []
        }
    }

    extension Census.Reader.Qualified {
        static func written(in text: Swift.String, from: [Swift.String] = []) -> [Self] {
            let pieces = text.split(separator: "::", omittingEmptySubsequences: false)
            return zip(pieces, pieces.dropFirst()).flatMap { before, after in
                let module = Swift.String(before.reversed().prefix(while: Self.isWord).reversed())
                guard !module.isEmpty else { return [Self]() }
                return Self.names(heading: after).map { .init(module: module, name: $0, from: from) }
            }
        }

        static func names(heading text: Swift.Substring) -> [Swift.String] {
            var rest = text
            var path: [Swift.String] = []
            var names: [Swift.String] = []
            while true {
                if rest.first == "`" { rest = rest.dropFirst() }
                let word = rest.prefix(while: Self.isWord)
                guard !word.isEmpty else { return names }
                path.append(Swift.String(word))
                names.append(path.joined(separator: "."))
                rest = rest[word.endIndex...]
                if rest.first == "`" { rest = rest.dropFirst() }
                guard rest.first == "." else { return names }
                rest = rest.dropFirst()
            }
        }

        static func isWord(_ character: Swift.Character) -> Swift.Bool {
            character.isLetter || character.isNumber || character == "_"
        }
    }
#endif
