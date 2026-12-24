#if Reader
    internal import Cardinal
    public import Census
    internal import Package_Graph_Syntax
    internal import SwiftParser
    internal import SwiftSyntax

    extension Census.Reader {
        public enum Walker {}
    }

    extension Census.Reader.Walker {
        static func facts(source: Swift.String, at location: Location, inTest: Swift.Bool = false) -> Census.Reader.Facts {
            let tree = Parser.parse(source: source)
            let visitor = Visitor(tree: tree, at: location)
            visitor.walk(tree)
            var facts = visitor.facts
            facts.lines = Self.lines(source)
            facts.gate = .init(statements: tree.statements)
            let conditions = Census.Reader.Conditions()
            conditions.walk(tree)
            facts.conditions = conditions.identifiers
            let mentioned = Census.Reader.Mentioned(tree: tree)
            mentioned.walk(tree)
            facts.mentions = mentioned.names.map { name, lines in
                .init(package: location.package, target: location.target, file: location.file, name: name, lines: lines)
            }
            facts.quoted = visitor.quoted
            facts.bare = visitor.bare
            facts.uses = visitor.uses.sorted { $0.key < $1.key }.map { name, count in
                .init(package: location.package, target: location.target, name: name, count: Cardinal(Swift.UInt(count)))
            }
            return inTest && Self.isGenerated(tree) ? .init(fixture: facts) : facts
        }

        static func isGenerated(_ tree: SourceFileSyntax) -> Swift.Bool {
            guard let head = tree.firstToken(viewMode: .sourceAccurate)?.leadingTrivia else { return false }
            return head.contains { piece in
                switch piece {
                case .lineComment(let text), .blockComment(let text), .docLineComment(let text), .docBlockComment(let text):
                    text.uppercased().contains("DO NOT EDIT")

                default: false
                }
            }
        }

        static func lines(_ source: Swift.String) -> Swift.Int {
            var count = 0
            var last: Swift.UInt8 = 0x0A
            for byte in source.utf8 {
                if byte == 0x0A { count += 1 }
                last = byte
            }
            return last == 0x0A ? count : count + 1
        }
    }
#endif
