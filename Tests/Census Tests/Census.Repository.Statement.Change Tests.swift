import Census
import Git
import GitHub_API
import JSON
import Testing

@Suite struct `Census.Repository.Statement.Change Tests` {
    static func change(_ fields: String) throws -> Census.Repository.Statement.Change {
        let text = #"{"repository":"invented/alpha""# + (fields.isEmpty ? "" : ",") + fields + "}"
        return try .init(Census.Statements.Repository(jsonString: text))
    }

    static func stated(_ fields: String, of held: Census.Repository.Statement) throws -> Census.Repository.Statement {
        .init(held, changing: try change(fields))
    }

    @Test func `a row names only the fields it holds`() throws {
        #expect(try Self.change("").named == [])
        let change = try Self.change(#""platforms":["linux"]"#)
        #expect(change.named == [.platforms])
        #expect(Census.Repository.Statement(.init(class: .atom), changing: change) == .init(class: .atom, platforms: ["linux"]))
    }

    @Test func `a row can name every field`() throws {
        let words = ["class", "readme", "vendor", "clash", "embedded-target", "upstream", "matches", "baseline", "ci", "role", "latest", "organization", "layer"]
        let others = ["governs", "platforms", "upstream-tests", "differences", "tagged", "names", "later", "exceptions"]
        let cleared = try Self.change((words + others).map { "\"\($0)\":null" }.joined(separator: ","))
        #expect(cleared == .init(.init(), naming: Set(Census.Repository.Statement.Field.allCases)))
    }

    @Test func `a row that names the class or the layer as null or empty, or the baseline as null, clears it`() throws {
        let commit = try #require(Git.Object.ID(rawValue: "00000000000000000000000000000000000000ab"))
        let held = Census.Repository.Statement(class: .atom, platforms: ["linux"], baselines: [.init(version: "1.0.0", commit: commit)], layer: .standard)
        for value in ["null", #""""#] {
            #expect(try Self.stated(#""class":\#(value),"layer":\#(value),"baseline":null"#, of: held) == .init(platforms: ["linux"]))
        }
    }

    @Test func `a row that names a text as null or empty clears it, and a list as null or empty`() throws {
        let held = Census.Repository.Statement(readme: "E", platforms: ["linux"], role: "kept", names: ["Door"])
        #expect(try Self.stated(#""readme":"","platforms":[],"names":null"#, of: held) == .init(role: "kept"))
        #expect(try Self.stated(#""differences":[]"#, of: held).differences == [])
        #expect(try Self.stated(#""differences":null"#, of: held).differences == nil)
    }

    @Test func `a row that names the differences states the fallbacks among them apart, and clears both`() throws {
        let stated = try Self.stated(#""differences":["A floor.","fallback `Box.parse`: UTF-16, stack/box#7"]"#, of: .init(class: .fork))
        #expect(stated.differences == ["A floor."])
        #expect(stated.fallbacks == ["fallback `Box.parse`: UTF-16, stack/box#7"])
        #expect(try Self.stated(#""role":"kept""#, of: stated).fallbacks == stated.fallbacks)
        #expect(try Self.stated(#""differences":["A floor."]"#, of: stated).fallbacks == [])
        #expect(try Self.stated(#""differences":null"#, of: stated) == .init(class: .fork))
    }

    @Test func `a row states a baseline as a whole commit id with its version, and one without its version is refused`() throws {
        let text = "00000000000000000000000000000000000000ab"
        let commit = try #require(Git.Object.ID(rawValue: text))
        let stated = try Self.stated(#""matches":"1.0.0","baseline":{"version":"1.0.0","commit":"\#(text)"}"#, of: .init(class: .fork))
        #expect(stated == .init(class: .fork, matches: "1.0.0", baselines: [.init(version: "1.0.0", commit: commit)]))
        #expect(stated.baseline == commit)
        #expect(throws: JSON.Error.self) { try Self.change(#""baseline":{"version":"1.0.0","commit":"1.0.0"}"#) }
        #expect(throws: JSON.Error.self) { try Self.change(#""baseline":"\#(text)""#) }
        #expect(throws: JSON.Error.self) { try Self.change(#""baseline":{"commit":"\#(text)"}"#) }
    }

    @Test func `a baseline of a new version is added, that of a version stated before is replaced, and the one in use is that of the version matched`() throws {
        let (first, second) = (Swift.String(repeating: "a", count: 40), Swift.String(repeating: "b", count: 40))
        let old = try Self.stated(#""matches":"6.0.1","baseline":{"version":"6.0.1","commit":"\#(first)"}"#, of: .init(class: .fork))
        let added = try Self.stated(#""baseline":{"version":"6.1.0","commit":"\#(second)"}"#, of: old)
        #expect(added.baselines.map(\.version) == ["6.0.1", "6.1.0"])
        #expect(added.baseline?.rawValue == first)
        #expect(try Self.stated(#""matches":"6.1.0""#, of: added).baseline?.rawValue == second)
        #expect(try Self.stated(#""matches":"7.0.0""#, of: added).baseline == nil)
        let corrected = try Self.stated(#""baseline":{"version":"6.0.1","commit":"\#(second)"}"#, of: added)
        #expect(corrected.baselines.map(\.commit.rawValue) == [second, second])
    }

    @Test(arguments: [true, false])
    func `a row states whether a repository governs the fleet's work, and null clears it`(value: Bool) throws {
        let stated = try Self.stated(#""governs":\#(value)"#, of: .init(class: .atom))
        #expect(stated == .init(class: .atom, governs: value))
        #expect(try Self.stated(#""governs":null"#, of: stated) == .init(class: .atom))
        #expect(throws: JSON.Error.self) { try Self.change(#""governs":"yes""#) }
    }

    @Test func `a row states the vendor and the clash apart, and null clears one`() throws {
        let stated = try Self.stated(#""vendor":"Example","clash":"Example's own SDK""#, of: .init(class: .composition))
        #expect(stated == .init(class: .composition, vendor: "Example", clash: "Example's own SDK"))
        #expect(try Self.stated(#""clash":null"#, of: stated) == .init(class: .composition, vendor: "Example"))
    }

    @Test func `a row's upstream counts name the proof, both or neither`() throws {
        let change = try Self.change(#""upstream-tests":3,"upstream-passing":2"#)
        #expect(change.named == [.proof])
        #expect(change.values.proof == .init(tests: 3, passing: 2))
        for fields in [#""upstream-tests":3"#, #""upstream-tests":2,"upstream-passing":3"#] {
            #expect(throws: Census.Statements.Refusal.self) { try Self.change(fields) }
        }
    }

    @Test func `a row states the later documents it answers, each with a reason on one line`() throws {
        let stated = try Self.stated(#""later":[{"document":"RFC 9846","follows":false,"reason":"Peers still speak it."}]"#, of: .init(class: .standard))
        #expect(stated == .init(class: .standard, later: [.init(document: .init(9846), follows: false, reason: "Peers still speak it.")]))
        #expect(try Self.stated(#""later":null"#, of: stated) == .init(class: .standard))
        let answer = #"{"document":"RFC 9846","follows":true,"reason":"It does."}"#
        for list in [
            #"{"document":"RFC 9846","follows":true,"reason":" "}"#, #"{"document":"RFC 9846","follows":true,"reason":"a\nb"}"#, "\(answer),\(answer)",
        ] {
            #expect(throws: Census.Statements.Refusal.self) { try Self.change("\"later\":[\(list)]") }
        }
        #expect(throws: JSON.Error.self) { try Self.change(#""later":[{"document":"BCP 47","follows":true,"reason":"It does."}]"#) }
    }

    @Test func `a row states its exceptions, each with an issue and who states it`() throws {
        let issue = try #require(Census.Exception.Issue("invented/alpha#4"))
        let change = try Self.change(#""exceptions":[{"kind":"linux","issue":"invented/alpha#4","who":"Ben"}]"#)
        #expect(change == .init(.init(exceptions: [.init(kind: .linux, issue: issue, who: "Ben")]), naming: [.exceptions]))
        for fields in [#"{"kind":"linux","issue":"four","who":"Ben"}"#, #"{"kind":"linux","issue":"invented/alpha#4","who":""}"#] {
            #expect(throws: Census.Statements.Refusal.self) { try Self.change("\"exceptions\":[\(fields)]") }
        }
    }
}
