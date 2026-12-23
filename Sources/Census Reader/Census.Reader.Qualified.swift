#if Reader
    internal import Census

    extension Census.Reader {
        /// A name written with its module in the text of a string literal, as a macro writes it into its expansion.
        struct Qualified: Hashable, Sendable {
            var module: Swift.String
            var name: Swift.String
        }
    }

    extension Census.Reader.Qualified {
        static func written(in text: Swift.String) -> [Self] {
            let pieces = text.split(separator: "::", omittingEmptySubsequences: false)
            return zip(pieces, pieces.dropFirst()).compactMap { before, after in
                let module = Swift.String(before.reversed().prefix(while: Self.isWord).reversed())
                let name = Swift.String(after.prefix(while: Self.isWord))
                guard !module.isEmpty, !name.isEmpty else { return nil }
                return .init(module: module, name: name)
            }
        }

        static func isWord(_ character: Swift.Character) -> Swift.Bool {
            character.isLetter || character.isNumber || character == "_"
        }
    }
#endif
