#if Reader
    public import Census
    import Product_Macro
    internal import SwiftParser
    internal import SwiftSyntax

    extension Census.Reader {
        @Memberwise
        public struct Declared: Hashable, Sendable {
            public let line: Swift.UInt
            public let name: Swift.String
        }
    }

    extension Census.Reader.Declared {
        public static func all(in source: Swift.String) -> Swift.Set<Self> {
            let tree = Parser.parse(source: source)
            let visitor = Visitor(tree: tree)
            visitor.walk(tree)
            return visitor.found
        }
    }
#endif
