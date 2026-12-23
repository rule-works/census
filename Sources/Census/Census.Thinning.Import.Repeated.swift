public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Thinning.Import {
    @Coded
    @Memberwise
    public struct Repeated: Hashable, Sendable {
        public let module: String
        public let kind: Kind
        public let depth: Cardinal?
        public let repositories: [Census.Repository.ID]
        public let targets: Cardinal
        public let files: Cardinal
    }
}

extension Census.Thinning.Import.Repeated: JSON.Coded {}
