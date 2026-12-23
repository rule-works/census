public import Package
public import Path
import Product_Macro
public import Tagged
public import Text

extension Census {
    @Memberwise
    public struct Mention: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let file: Path
        public let name: String
        public let lines: [Text.Line.Number]
    }
}
