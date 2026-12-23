import Product_Macro

extension Census.Interface.Change {
    @Memberwise
    struct Key: Hashable, Sendable {
        let module: String
        let kind: String
        let name: String

        func lies(in type: Self) -> Bool { module == type.module && (name.hasPrefix(type.name + ".") || name.hasPrefix(type.name + ": ")) }
    }
}
