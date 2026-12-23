public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Mention {
    @Coded
    @Memberwise
    public struct Report: Hashable, Sendable {
        public let module: String
        public let name: String
        public let declaring: [Census.Repository.ID]
        public let uses: [Use]
        public let left: Cardinal
        public let unread: [Census.Repository.ID]
    }
}

extension Census.Mention.Report {
    public static let bound: Cardinal = 200

    public static let most: Cardinal = 1_000
}

extension Census.Mention.Report: JSON.Coded {}
