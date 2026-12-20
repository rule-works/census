public import Cardinal
public import JSON
import JSON_Macros

extension Census.Thinning {
    @Coded
    public struct Size: Hashable, Sendable {
        public let lines: Cardinal
        public let targets: Cardinal

        public init(lines: Cardinal, targets: Cardinal) {
            self.lines = lines
            self.targets = targets
        }
    }
}

extension Census.Thinning.Size: JSON.Coded {}
