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
            var hash: Swift.UInt64 = 0xcbf2_9ce4_8422_2325
            var count = 0
            func mix(_ text: Swift.String) {
                for byte in text.utf8 {
                    hash ^= Swift.UInt64(byte)
                    hash = hash &* 0x0000_0100_0000_01b3
                }
                hash ^= 0xff
                hash = hash &* 0x0000_0100_0000_01b3
                count += 1
            }
            var previous: TokenKind = .endOfFile
            for token in items.tokens(viewMode: .sourceAccurate) {
                defer { previous = token.tokenKind }
                switch token.tokenKind {
                case .identifier where previous == .period:
                    mix(token.text)

                case .identifier, .dollarIdentifier:
                    let index = names[token.text] ?? names.count
                    names[token.text] = index
                    mix("#\(index)")

                case .integerLiteral, .floatLiteral:
                    mix("#number")

                case .stringSegment:
                    mix("#string")

                case .regexLiteralPattern:
                    mix("#regex")

                case .endOfFile:
                    break

                default:
                    mix(token.text)
                }
            }
            guard count >= Census.Copy.tokens else { return "" }
            let hex = Swift.String(hash, radix: 16)
            return Swift.String(repeating: "0", count: 16 - hex.utf8.count) + hex
        }
    }
#endif
