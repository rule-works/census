#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        enum Digest {}
    }

    extension Census.Reader.Walker.Digest {
        static func of(_ items: CodeBlockItemListSyntax?) -> Swift.String {
            guard let items else { return "" }
            var names: [Swift.String: Swift.Int] = [:]
            var print = Census.Reader.Walker.Fingerprint()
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

                case .integerLiteral, .floatLiteral:
                    Census.Reader.Walker.Fingerprint.mix("#number", into: &print)

                case .stringSegment:
                    Census.Reader.Walker.Fingerprint.mix("#string", into: &print)

                case .regexLiteralPattern:
                    Census.Reader.Walker.Fingerprint.mix("#regex", into: &print)

                case .endOfFile:
                    break

                default:
                    Census.Reader.Walker.Fingerprint.mix(token.text, into: &print)
                }
            }
            return print.count >= Census.Copy.tokens ? Census.Reader.Walker.Fingerprint.text(print) : ""
        }
    }
#endif
