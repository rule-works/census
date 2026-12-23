public import Cardinal
public import JSON
import JSON_Macros
import JSON_Time
import Product_Macro
public import Time

extension Census.Sweep {
    @Coded
    @Memberwise
    public struct Job: Hashable, Sendable {
        public let name: String
        @Default(nil) public let part: String?
        @Default(nil) public let tested: Cardinal?
        @Default(nil) public let members: Cardinal?
        @Default(nil) public let files: Cardinal?
        @Default(nil) public let build: Cardinal?
        @Default(nil) public let test: Cardinal?
        @Default(nil) public let rounds: Cardinal?
        @Default(nil) public let seconds: Cardinal?
        @Default(nil) public let queued: Time.Instant?
        @Default(nil) public let started: Time.Instant?
        @Default(nil) public let completed: Time.Instant?
        @Default("") public let conclusion: String
    }
}

extension Census.Sweep.Job {
    public var ran: Int64? { Int64(ran: self) }

    public var waited: Int64? { Int64(waited: self) }
}

extension Int64 {
    init?(ran job: Census.Sweep.Job) {
        guard let started = job.started, let completed = job.completed, completed.seconds >= started.seconds else { return nil }
        self = completed.seconds - started.seconds
    }

    init?(waited job: Census.Sweep.Job) {
        guard let queued = job.queued, let started = job.started, started.seconds >= queued.seconds else { return nil }
        self = started.seconds - queued.seconds
    }
}

extension Census.Sweep.Job: JSON.Coded {}
