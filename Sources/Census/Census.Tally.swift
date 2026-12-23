public import Cardinal
import Product_Macro

extension Census {
    @Memberwise
    public struct Tally: Hashable, Sendable {
        @Default(0) public let revisions: Cardinal
        @Default(0) public let packages: Cardinal
        @Default(0) public let dependencies: Cardinal
        @Default(0) public let products: Cardinal
        @Default(0) public let targets: Cardinal
        @Default(0) public let declarations: Cardinal
        @Default(0) public let traits: Cardinal
        @Default(0) public let requirements: Cardinal
        @Default(0) public let imports: Cardinal
        @Default(0) public let failures: Cardinal
        @Default(0) public let written: Cardinal
        @Default(0) public let members: Cardinal
        @Default(0) public let extensions: Cardinal
        @Default(0) public let uses: Cardinal
        @Default(0) public let calls: Cardinal
        @Default(0) public let references: Cardinal
        @Default(0) public let resolved: Cardinal
    }
}
