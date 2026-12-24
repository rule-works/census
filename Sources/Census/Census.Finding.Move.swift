public import Git
import Git_JSON
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Finding {
    @Coded(nulls: .omitted)
    @Memberwise
    public struct Move: Hashable, Sendable {
        public let declaration: String
        public let file: Git.Path?
        public let line: Int
        public let replacement: String
        public let users: [String]
        public let level: Census.Finding.Move.Level
    }
}

extension Census.Finding.Move {
    public enum Level: String, CaseIterable, Hashable, Sendable {
        case warning
        case error
    }
}

extension Census.Finding.Move: JSON.Coded {}
extension Census.Finding.Move.Level: JSON.Coded {}
