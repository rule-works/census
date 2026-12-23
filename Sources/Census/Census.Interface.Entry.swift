import Product_Macro

extension Census.Interface {
    @Memberwise
    public struct Entry: Hashable, Sendable {
        public let module: String
        public let kind: String
        public let name: String
        public let declaration: String
    }
}

extension Census.Interface.Entry {
    public static let manifest = "Package.swift"
    public static let conformance = "conformance"
    public static let platform = "platform"
    public static let tools = "tools version"

    static let types: Set<String> = ["struct", "enum", "class", "actor", "protocol"]
}

extension Census.Interface {
    public var entries: [Entry] {
        symbols.flatMap { symbol in
            [Entry(module: symbol.module, kind: symbol.kind, name: symbol.name, declaration: symbol.declaration)]
                + symbol.conformances.map { conformance in
                    let name = conformance.firstRange(of: " where ").map { String(conformance[..<$0.lowerBound]) } ?? conformance
                    return Entry(module: symbol.module, kind: Entry.conformance, name: symbol.name + ": " + name, declaration: conformance)
                }
        }
    }
}
