#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        enum Passages {}
    }

    extension Census.Reader.Walker.Passages {
        static let short = 15

        static func statements(_ items: CodeBlockItemListSyntax?) -> [Swift.String] {
            guard let items else { return [] }
            let blocks = Blocks(viewMode: .sourceAccurate)
            blocks.walk(items)
            var seen: Swift.Set<Swift.String> = []
            return blocks.lists.flatMap(Self.runs).filter { seen.insert($0).inserted }
        }

        static func numbers(_ node: some SyntaxProtocol) -> [Swift.String] {
            var seen: Swift.Set<Swift.String> = []
            return node.tokens(viewMode: .sourceAccurate).compactMap { token in
                guard case .integerLiteral(let text) = token.tokenKind, let number = Self.number(text) else { return nil }
                return seen.insert(number).inserted ? number : nil
            }
        }
    }

    extension Census.Reader.Walker.Passages {
        static func runs(_ list: CodeBlockItemListSyntax) -> [Swift.String] {
            let statements = list.map(Self.words)
            let alone = statements.map(Self.fingerprint)
            return statements.indices.compactMap { start in
                var words: [Word] = []
                var end = start
                while end < statements.endIndex, words.count < Census.Passage.tokens {
                    words += statements[end]
                    end += 1
                }
                guard words.count >= Census.Passage.tokens else { return nil }
                let kinds = Swift.Set(alone[start..<end]).count
                let isList = (kinds == 1 && end - start > 1 || kinds == 2 && end - start > 3) && words.count / (end - start) < Self.short
                return isList ? nil : Self.fingerprint(words)
            }
        }

        static func fingerprint(_ words: [Word]) -> Swift.String {
            var names: [Swift.String: Swift.Int] = [:]
            var print = Census.Reader.Walker.Fingerprint()
            for word in words {
                switch word {
                case .text(let text): Census.Reader.Walker.Fingerprint.mix(text, into: &print)

                case .name(let name):
                    let index = names[name] ?? names.count
                    names[name] = index
                    Census.Reader.Walker.Fingerprint.mix("#\(index)", into: &print)
                }
            }
            return Census.Reader.Walker.Fingerprint.text(print)
        }

        static func words(_ statement: CodeBlockItemSyntax) -> [Word] {
            let tokens = Swift.Array(statement.tokens(viewMode: .sourceAccurate))
            var words: [Word] = []
            var index = tokens.startIndex
            while index < tokens.endIndex {
                let token = tokens[index]
                let before = index > tokens.startIndex ? tokens[index - 1].tokenKind : .endOfFile
                let after = index + 1 < tokens.endIndex ? tokens[index + 1].tokenKind : .endOfFile
                let isLabel = after == .colon && (before == .leftParen || before == .comma)
                if Self.isName(token), before != .period, !isLabel {
                    var chain = [token.text]
                    while index + 2 < tokens.endIndex, tokens[index + 1].tokenKind == .period, case .identifier = tokens[index + 2].tokenKind {
                        chain.append(tokens[index + 2].text)
                        index += 2
                    }
                    let name = chain.joined(separator: ".")
                    words.append(Self.isKept(chain) ? .text(name) : .name(name))
                } else if token.tokenKind != .endOfFile {
                    words.append(.text(token.text))
                }
                index += 1
            }
            return words
        }

        static func isName(_ token: TokenSyntax) -> Swift.Bool {
            switch token.tokenKind {
            case .identifier, .dollarIdentifier, .keyword(.self), .keyword(.Self): true
            default: false
            }
        }

        static func isKept(_ chain: [Swift.String]) -> Swift.Bool {
            guard let first = chain.first else { return false }
            return first == "self" && chain.count > 1 || chain.count == 1 && Census.Reader.Walker.Visitor.capitalised(first)
        }

        static func number(_ text: Swift.String) -> Swift.String? {
            guard text.hasPrefix("0x") else { return nil }
            let digits = text.dropFirst(2).filter { $0 != "_" }.drop { $0 == "0" }.lowercased()
            return digits.utf8.count >= 8 && Swift.Set(digits).count >= 5 ? digits : nil
        }
    }
#endif
