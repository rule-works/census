public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census {
    @Coded
    public struct Height: Hashable, Sendable {
        public let package: Census.Package.ID
        public let height: Cardinal

        public init(package: Census.Package.ID, height: Cardinal) {
            self.package = package
            self.height = height
        }
    }
}

extension Array where Element == Census.Height {
    public init(_ heights: [Census.Package.ID: Int]) {
        self = heights.map { Census.Height(package: $0.key, height: Cardinal(UInt(Swift.max(0, $0.value)))) }
            .sorted { $0.package.underlying.utf8.lexicographicallyPrecedes($1.package.underlying.utf8) }
    }
}

extension Census.Height: JSON.Coded {}
