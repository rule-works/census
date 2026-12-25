import Cardinal
import Census
import Git
import JSON
import Testing
import Time

@Suite struct `Census.Readiness Tests` {
    static let head = Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!
    static let other = Git.Object.ID(rawValue: Swift.String(repeating: "b", count: 40))!
    static let moment = Time.Instant(secondsSinceUnixEpoch: 100)

    static func standing(
        _ state: Census.Standing.State,
        head: Git.Object.ID = head,
        failed: [Census.Readiness.Reason] = [],
        waiting: [Census.Readiness.Reason] = [],
        beneath: [Census.Repository.ID] = []
    ) -> Census.Standing {
        .init(repository: "invented/alpha", head: head, state: state, failed: failed, waiting: waiting, beneath: beneath, readied: moment)
    }

    static func readiness(
        _ standing: Census.Standing?,
        head: Git.Object.ID? = head,
        below: [Census.Repository.ID: Census.Standing.State] = [:]
    ) -> Census.Readiness {
        .init(repository: "invented/alpha", head: head, standing: standing, below: below)
    }

    @Test func `a ready standing of the present head is ready and says when it was last ready`() {
        let readiness = Self.readiness(Self.standing(.ready))
        #expect(readiness.state == .ready)
        #expect(readiness.isReady)
        #expect(readiness.missing == [])
        #expect(readiness.readied == Self.moment)
    }

    @Test func `a standing of another head, or none, is rechecking and no result of it counts`() {
        for standing in [Self.standing(.ready, head: Self.other), nil] {
            let readiness = Self.readiness(standing)
            #expect(readiness.state == .rechecking)
            #expect(!readiness.isReady)
            #expect(readiness.reasons == [.unread])
        }
        #expect(Self.readiness(Self.standing(.ready, head: Self.other)).readied == Self.moment)
        #expect(Self.readiness(Self.standing(.ready), head: nil).missing == ["no head read"])
    }

    @Test func `the own failed and awaited checks are named`() {
        let failed = Census.Readiness.Reason(kind: .check(.linux), state: .red, text: "red")
        let notReady = Self.readiness(Self.standing(.notReady, failed: [failed], waiting: [.unchecked(.macos)]))
        #expect(notReady.state == .notReady)
        #expect(notReady.missing == ["linux: red", "macos: waiting for a result of its present inputs"])
        let rechecking = Self.readiness(Self.standing(.rechecking, waiting: [.unchecked(.macos)]))
        #expect(rechecking.state == .rechecking)
    }

    @Test func `a package beneath that is not ready keeps a passed package from being ready`() {
        let standing = Self.standing(.ready, beneath: ["invented/beta", "invented/gamma"])
        let rechecking = Self.readiness(standing, below: ["invented/beta": .rechecking, "invented/gamma": .rechecking])
        #expect(rechecking.state == .rechecking)
        #expect(!rechecking.isReady)
        #expect(rechecking.beneath == ["invented/beta", "invented/gamma"])
        #expect(rechecking.reasons == [.beneath(failed: false)])
        let failed = Self.readiness(standing, below: ["invented/beta": .rechecking, "invented/gamma": .notReady])
        #expect(failed.state == .notReady)
        #expect(failed.reasons == [.beneath(failed: true)])
    }

    @Test func `a reason gives its sentence, its kind reads back, and the answer reads back`() throws {
        typealias Reason = Census.Readiness.Reason
        for kind in Reason.Kind.allCases {
            #expect(Reason.Kind(rawValue: kind.rawValue) == kind)
            for state in Reason.State.allCases {
                let reason = Reason(kind: kind, state: state, text: "why")
                #expect(reason.description == (kind == .head ? "why" : "\(kind.rawValue): why"))
                #expect(try Reason.deserialize(Reason.serialize(reason)) == reason)
            }
        }
        let readiness = Self.readiness(Self.standing(.ready, beneath: ["invented/beta"]))
        #expect(try Census.Readiness.deserialize(Census.Readiness.serialize(readiness)) == readiness)
    }

    @Test func `a reason stored before causes were named reads back without one`() throws {
        let stored = #"{"kind":"linux","state":"missing","text":"why"}"#
        #expect(try Census.Readiness.Reason(json: JSON.parse(stored)) == .init(kind: .check(.linux), state: .missing, text: "why"))
        let reason = Census.Readiness.Reason.unchecked(.linux).because([.compiler, .unmeasured])
        #expect(try Census.Readiness.Reason.deserialize(Census.Readiness.Reason.serialize(reason)) == reason)
    }
}
