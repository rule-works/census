import Cardinal
import Census
import Testing

@Suite struct `Census.Rule.Reading Tests` {
    @Test func `a package whose manifest does not evaluate, or with no class, is not read`() {
        let reading = Census.Rule.Reading(
            .duplicatePath,
            packages: [
                .init(class: .atom, packages: 3),
                .init(class: .atom, isCurrent: false, packages: 2),
                .init(class: .atom, isUnread: true, packages: 1),
                .init(class: nil, packages: 4),
                .init(class: .product, packages: 5),
            ],
            forks: []
        )
        #expect(reading.read == 3)
        #expect(
            reading.unread == [
                .init(reason: "its manifest does not evaluate", packages: 1),
                .init(reason: "no class is stated for its repository", packages: 4),
                .init(reason: "read by an older reader", packages: 2),
            ]
        )
    }

    @Test func `a fork rule with no field to compare reads nothing`() {
        let forks: [Census.Rule.Reading.Forks] = [.init(upstream: true, matches: false, latest: false, tagged: false, forks: 9)]
        let stale = Census.Rule.Reading(.staleFork, packages: [], forks: forks)
        #expect(!stale.isRead)
        #expect(stale.unread == [.init(reason: "no matched version is stated", packages: 9)])
        let tag = Census.Rule.Reading(.upstreamTag, packages: [], forks: forks)
        #expect(tag.unread == [.init(reason: "the upstream's tags were not read", packages: 9)])
        #expect(tag.description == "upstream tag: not read; 9 not read: the upstream's tags were not read")
    }

    @Test func `a fork is asked for its baseline once it states an upstream and a version, whatever is newest`() {
        let forks: [Census.Rule.Reading.Forks] = [
            .init(upstream: true, matches: true, latest: false, tagged: false, forks: 4), .init(upstream: true, matches: false, latest: true, tagged: false, forks: 1),
        ]
        let missing = Census.Rule.Reading(.missingBaseline, packages: [], forks: forks)
        #expect(missing.read == 4)
        #expect(missing.unread == [.init(reason: "no matched version is stated", packages: 1)])
    }

    @Test func `a rule that judges no class of the run reads nothing`() {
        let reading = Census.Rule.Reading(.generalBody, packages: [.init(class: .atom, packages: 2)], forks: [])
        #expect(reading == .init(rule: .generalBody, read: 0))
    }
}
