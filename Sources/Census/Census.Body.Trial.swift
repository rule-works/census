public import Package
public import Path
import Product_Macro
public import Tagged

extension Census.Body {
    @Memberwise
    public struct Trial: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let `class`: Census.Repository.Class
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let owner: Census.Declaration.Path
        public let member: String
        public let file: Path::Path
        public let line: UInt
        @Default([]) public let named: [Census.Package.ID]
        @Default(nil) public let lowest: Census.Package.ID?
        @Default([]) public let outside: [String]
        public var kinds: Set<Kind> = []
    }
}
