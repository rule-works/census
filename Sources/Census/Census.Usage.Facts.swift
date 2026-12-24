import Product_Macro

extension Census.Usage {
    @Memberwise
    public struct Facts: Hashable, Sendable {
        @Default([]) public let targets: [Target]
        @Default([]) public let declarations: [Declaration]
        @Default([]) public let members: [Member]
        @Default([]) public let extensions: [Extension]
        @Default([]) public let uses: [Name]
        @Default([]) public let calls: [Name]
        @Default([]) public let references: [Reference]
        @Default([]) public let mentions: [Mention]
    }
}
