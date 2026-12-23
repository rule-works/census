#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        struct Digest {
            var shape = ""
            var words: [Swift.String] = []
        }
    }

    extension Census.Reader.Walker.Digest {
        init(_ items: CodeBlockItemListSyntax?, in declaration: some SyntaxProtocol) {
            guard let items else { return }
            let bound = Census.Reader.Walker.Digest.Bound(Syntax(declaration)).names
            let own = Self.enclosing(Syntax(declaration))
            var names: [Swift.String: Swift.Int] = [:]
            var print = Census.Reader.Walker.Fingerprint()
            var words: [Swift.String] = []
            var previous: TokenKind = .endOfFile
            for token in items.tokens(viewMode: .sourceAccurate) {
                defer { previous = token.tokenKind }
                switch token.tokenKind {
                case .identifier where previous == .period:
                    Census.Reader.Walker.Fingerprint.mix(token.text, into: &print)

                case .identifier, .dollarIdentifier:
                    let index = names[token.text] ?? names.count
                    names[token.text] = index
                    Census.Reader.Walker.Fingerprint.mix("#\(index)", into: &print)
                    let name = Census.Reader.Walker.Visitor.strip(token.text)
                    if case .dollarIdentifier = token.tokenKind {
                        words.append("=")
                    } else if bound.contains(name), !Self.labels(token) {
                        words.append("=")
                    } else {
                        words.append(own.contains(name) ? "Self" : name)
                    }

                case .integerLiteral, .floatLiteral:
                    Census.Reader.Walker.Fingerprint.mix("#number", into: &print)
                    words.append(Self.kept(token.text))

                case .stringSegment:
                    Census.Reader.Walker.Fingerprint.mix("#string", into: &print)
                    words.append(Self.kept("\"\(token.text)\""))

                case .regexLiteralPattern:
                    Census.Reader.Walker.Fingerprint.mix("#regex", into: &print)
                    words.append(Self.kept("/\(token.text)/"))

                case .endOfFile:
                    break

                default:
                    Census.Reader.Walker.Fingerprint.mix(token.text, into: &print)
                }
            }
            guard print.count >= Census.Copy.tokens else { return }
            shape = Census.Reader.Walker.Fingerprint.text(print)
            self.words = words
        }

        private static func labels(_ token: TokenSyntax) -> Swift.Bool {
            token.parent?.as(LabeledExprSyntax.self)?.label?.id == token.id
        }

        private static func kept(_ text: Swift.String) -> Swift.String {
            guard text.utf8.count > 48 || text.contains(where: \.isNewline) else { return text }
            var print = Census.Reader.Walker.Fingerprint()
            Census.Reader.Walker.Fingerprint.mix(text, into: &print)
            let start = Swift.String(text.prefix { !$0.isNewline }.prefix(32))
            return "\(start)…\(Census.Reader.Walker.Fingerprint.text(print))"
        }

        private static func enclosing(_ declaration: Syntax) -> Swift.Set<Swift.String> {
            var names: Swift.Set<Swift.String> = []
            var current = declaration
            while let parent = current.parent {
                let named =
                    parent.as(StructDeclSyntax.self)?.name ?? parent.as(ClassDeclSyntax.self)?.name ?? parent.as(EnumDeclSyntax.self)?.name
                    ?? parent.as(ActorDeclSyntax.self)?.name ?? parent.as(ProtocolDeclSyntax.self)?.name
                if let named { names.insert(Census.Reader.Walker.Visitor.strip(named.text)) }
                if let extended = parent.as(ExtensionDeclSyntax.self) {
                    names.formUnion(Census.Reader.Walker.Visitor.chain(extended.extendedType)?.1 ?? [])
                }
                current = parent
            }
            return names
        }
    }
#endif
