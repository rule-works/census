import Product_Macro

extension Census.Interface.Change {
    @Memberwise
    struct Key: Hashable, Sendable {
        let module: String
        let kind: String
        let name: String

        func lies(in types: Set<Substring>) -> Bool {
            name.indices.contains { index in
                (name[index] == "." || name[index...].hasPrefix(": ")) && types.contains(name[..<index])
            }
        }
    }
}
