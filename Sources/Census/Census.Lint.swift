public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census {
    @Coded
    public struct Lint: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let tool: Tool
        public let measured: Bool
        public let findings: Cardinal
        public let notes: Cardinal
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            tool: Tool,
            measured: Bool = true,
            findings: Cardinal,
            notes: Cardinal = 0,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.tool = tool
            self.measured = measured
            self.findings = measured ? findings : 0
            self.notes = measured ? notes : 0
            self.run = run
            self.at = at
        }
    }
}

extension Census.Lint {
    public static func named(_ counts: [Census.Lint]) -> String {
        let found = counts.filter { $0.findings > 0 }
        let total = found.reduce(0) { $0 + Int(clamping: $1.findings) }
        let tools = found.map { "\($0.tool) \(Int(clamping: $0.findings))" }.joined(separator: ", ")
        return "\(total) findings (\(tools))"
    }
}

extension Census.Lint {
    static func judged(_ counts: [Census.Lint]) -> (state: Census.Check.State, detail: String)? {
        guard let newest = counts.max(by: { $0.at.seconds < $1.at.seconds }) else { return nil }
        let found = counts.filter { $0.head == newest.head && $0.measured && $0.findings > 0 }
        return found.isEmpty ? (.green, "zero findings") : (.red, named(found))
    }
}

extension Census.Lint: JSON.Coded {}
