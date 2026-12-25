public import Cardinal
public import Git
import Product_Macro
public import Time

extension Census {
    // UNFROZEN: A record of fields still being designed.
    @Memberwise
    public struct Replay: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let run: String
        public let at: Time.Instant
        public let resident: [Cardinal]
        public let running: Cardinal
    }
}

extension Census.Check {
    public init(replay: Census.Replay, controls: Census.Controls = .made) {
        let (state, detail) = controls.fails(.replay) ? Census.Replay.judged(replay) : (.notrun, Census.Controls.unmeasured)
        self.init(repository: replay.repository, head: replay.head, kind: .replay, state: state, detail: detail, run: replay.run, at: replay.at)
    }
}

extension Census.Replay {
    static let passes = 4

    static let allowance = 16 << 20

    static func judged(_ replay: Self) -> (state: Census.Check.State, detail: String) {
        let resident = replay.resident.map { Int(clamping: UInt($0)) }
        guard resident.count > passes else {
            return (.notrun, "not measured: \(resident.dropFirst().count) passes of the load, fewer than \(passes)")
        }
        let held = resident.dropFirst()
        let rose = zip(held, held.dropFirst()).allSatisfy { $0 < $1 }
        let total = (held.last ?? 0) - (held.first ?? 0)
        let read = "resident memory before the load and after each pass: \(resident.map { "\($0 >> 20)" }.joined(separator: ", ")) MiB"
        var found: [String] = []
        if rose && total > allowance {
            found.append("memory keeps growing across the passes, by \(total >> 20) MiB after the first")
        }
        if replay.running > 0 {
            found.append("\(replay.running) statements still ran after the load was over")
        }
        guard !found.isEmpty else { return (.green, "\(read); no statement ran after the load") }
        return (.red, "\(found.joined(separator: "; ")); \(read)")
    }
}
