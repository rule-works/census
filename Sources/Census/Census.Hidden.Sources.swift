public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Hidden {
    @Coded
    @Memberwise
    public struct Sources: Hashable, Sendable {
        public let taskLocal: Cardinal
        public let global: Cardinal
        public let clock: Cardinal
        public let random: Cardinal
        public let environment: Cardinal
        public let files: Cardinal
        public let network: Cardinal
        public let processes: Cardinal
    }
}

extension Census.Hidden.Sources {
    public static let names = ["task local", "global", "clock", "random", "environment", "files", "network", "processes"]
}

extension Array where Element == Cardinal {
    public init(_ sources: Census.Hidden.Sources) {
        self = [
            sources.taskLocal, sources.global, sources.clock, sources.random,
            sources.environment, sources.files, sources.network, sources.processes,
        ]
    }
}

extension Census.Hidden.Sources: JSON.Coded {}
