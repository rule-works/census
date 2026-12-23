public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Tagged
public import Time

extension Census.Sweep {
    @Coded
    @Memberwise
    public struct Held: Hashable, Sendable {
        public let id: ID
        public let kind: Census.Check.Kind
        public let run: String
        public let started: Time.Instant?
        public let at: Time.Instant
        public let partial: Bool
        public let rule: String
        public let swift: String
        public let image: String
        public let results: Cardinal
        public let green: Cardinal
        public let red: Cardinal
        @Default(nil) public let ran: Int64?
        @Default(nil) public let waited: Int64?
        @Default([]) public let jobs: [Census.Sweep.Job]
        @Default([]) public let totals: [Census.Lint.Total]
    }
}

extension Census.Sweep {
    public typealias ID = Tagged<Census.Sweep, Int>
}

extension Census.Sweep.Held {
    public func with(jobs: [Census.Sweep.Job], totals: [Census.Lint.Total]) -> Self { Self.with(self, jobs: jobs, totals: totals) }

    static func with(_ held: Self, jobs: [Census.Sweep.Job], totals: [Census.Lint.Total]) -> Self {
        .init(
            id: held.id,
            kind: held.kind,
            run: held.run,
            started: held.started,
            at: held.at,
            partial: held.partial,
            rule: held.rule,
            swift: held.swift,
            image: held.image,
            results: held.results,
            green: held.green,
            red: held.red,
            ran: held.ran,
            waited: held.waited,
            jobs: jobs,
            totals: totals
        )
    }
}

extension Census.Sweep.Held: JSON.Coded {}
