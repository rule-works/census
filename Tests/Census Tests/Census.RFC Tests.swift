import Census
import JSON
import Tagged
import Testing

@Suite struct `Census.RFC Tests` {
    static func link(_ document: Int, _ relation: Census.RFC.Relation, _ later: Int) -> Census.RFC.Link {
        .init(document: .init(document), relation: relation, later: .init(later))
    }

    static func finding(_ package: Census.Package.ID, _ links: [Census.RFC.Link], answered: [Int] = []) -> Census.Finding? {
        .init(of: package, in: .init(links), answered: answered.map { .init(document: .init($0), follows: false, reason: "On purpose.") })
    }

    @Test(arguments: [("RFC0791", 791), ("RFC 9846", 9846), ("rfc3986", 3986)])
    func `a document is read with and without its space and zeros`(text: String, number: Int) {
        #expect(Census.RFC(rawValue: text) == .init(number))
    }

    @Test(arguments: ["BCP47", "RFC", "RFC 0", "RFC -1", "RFC 1a", ""])
    func `a text that is no number of an RFC is refused`(text: String) {
        #expect(Census.RFC(rawValue: text) == nil)
    }

    @Test func `the name of a package gives the documents it implements`() {
        #expect([Census.RFC](named: "stack/ietf-rfc-3986") == [.init(3986)])
        #expect([Census.RFC](named: "stack/ietf-rfc-9110-9112") == [.init(9110), .init(9112)])
        for name in ["stack/ietf-rfc", "stack/ietf-bcp-47", "stack/iso-9075", "rfc-1/pair"] {
            #expect([Census.RFC](named: .init(name)).isEmpty)
        }
    }

    @Test func `a replaced, a changed and an untouched document are told apart`() {
        let links = [Self.link(1, .replaced, 11), Self.link(2, .changed, 12), Self.link(3, .replaced, 11), Self.link(3, .changed, 12)]
        #expect(Self.finding("stack/ietf-rfc-1", links) == .init(rule: .replacedDocument, package: "stack/ietf-rfc-1", detail: "RFC 1 was replaced by RFC 11"))
        #expect(Self.finding("stack/ietf-rfc-2", links) == .init(rule: .changedDocument, package: "stack/ietf-rfc-2", detail: "RFC 2 was changed by RFC 12"))
        let both = Self.finding("stack/ietf-rfc-3", links)
        #expect(both == .init(rule: .replacedDocument, package: "stack/ietf-rfc-3", detail: "RFC 3 was replaced by RFC 11 and changed by RFC 12"))
        #expect(Self.finding("stack/ietf-rfc-4", links) == nil)
    }

    @Test func `an answer ends the finding for its document, and a newer document opens it again`() {
        let links = [Self.link(2, .changed, 12), Self.link(2, .changed, 13)]
        #expect(Self.finding("stack/ietf-rfc-2", links, answered: [12, 13]) == nil)
        #expect(Self.finding("stack/ietf-rfc-2", links, answered: [12])?.detail == "RFC 2 was changed by RFC 13")
        #expect(Self.finding("stack/ietf-rfc-2", links + [Self.link(2, .changed, 14)], answered: [12, 13])?.detail == "RFC 2 was changed by RFC 14")
    }

    @Test func `a package that names several documents is judged for each`() {
        let links = [Self.link(1, .replaced, 11), Self.link(2, .changed, 12)]
        #expect(Self.finding("stack/ietf-rfc-1-2", links)?.detail == "RFC 1 was replaced by RFC 11; RFC 2 was changed by RFC 12")
        #expect(Self.finding("stack/ietf-rfc-1-2", links, answered: [11])?.rule == .changedDocument)
    }

    @Test func `a later document that was itself replaced gives way to the newest`() {
        let links = [
            Self.link(1, .replaced, 11), Self.link(1, .replaced, 21), Self.link(11, .replaced, 21), Self.link(1, .changed, 12), Self.link(12, .replaced, 21),
            Self.link(2, .changed, 12), Self.link(3, .changed, 5), Self.link(5, .replaced, 6), Self.link(6, .replaced, 5),
        ]
        #expect(Self.finding("stack/ietf-rfc-1", links)?.detail == "RFC 1 was replaced by RFC 21")
        #expect(Self.finding("stack/ietf-rfc-2", links)?.detail == "RFC 2 was changed by RFC 21 (which replaced RFC 12)")
        #expect(Self.finding("stack/ietf-rfc-3", links)?.detail == "RFC 3 was changed by RFC 5")
    }

    @Test func `an answer is written as its document, whether it is followed, and why`() throws {
        let text = #"{"document":"RFC 9846","follows":false,"reason":"Peers still speak it."}"#
        let answer = Census.RFC.Answer(document: .init(9846), follows: false, reason: "Peers still speak it.")
        #expect(try Census.RFC.Answer(jsonString: text) == answer)
        #expect(answer.json.serialize() == text)
    }
}
