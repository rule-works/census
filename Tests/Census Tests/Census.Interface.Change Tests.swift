import Census
import Git
import Testing
import Time

@Suite struct `Census.Interface.Change Tests` {
    static func interface(_ symbols: [Census.Interface.Symbol]) -> Census.Interface {
        .init(
            repository: "stack/box",
            head: Git.Object.ID(rawValue: "000000000000000000000000000000000000000a")!,
            platform: "linux",
            run: "https://invented.example/runs/1",
            at: .init(secondsSinceUnixEpoch: 1_795_000_000),
            symbols: symbols
        )
    }

    static func symbol(_ kind: String, _ name: String, _ declaration: String, _ conformances: [String] = []) -> Census.Interface.Symbol {
        .init(module: "Box", kind: kind, name: name, declaration: declaration, conformances: conformances)
    }

    static func changes(from earlier: [Census.Interface.Symbol], to later: [Census.Interface.Symbol]) -> [Census.Interface.Change] {
        Census.Interface.Change.all(in: interface(later).shifts(since: interface(earlier)))
    }

    static let side = symbol("enum", "Side", "enum Side")
    static let box = symbol("struct", "Box", "struct Box", ["Swift.Sendable", "Swift.Equatable where Value: Equatable"])

    @Test func `a removed function, a changed parameter type and a new enum case break, and a new function does not`() {
        let changes = Self.changes(
            from: [Self.side, Self.symbol("func", "open(_:)", "func open(_ box: Box)"), Self.symbol("func", "close()", "func close()")],
            to: [
                Self.side, Self.symbol("func", "open(_:)", "func open(_ box: borrowing Box)"), Self.symbol("enum.case", "Side.left", "case left"),
                Self.symbol("func", "turn()", "func turn()"),
            ]
        )
        #expect(changes.filter(\.isBreaking).map(\.name).sorted() == ["Side.left", "close()", "open(_:)"])
        #expect(changes.filter { !$0.isBreaking }.map(\.name) == ["turn()"])
        #expect(changes.map(\.description).contains("func open(_:) of Box was func open(_ box: Box) and is func open(_ box: borrowing Box)"))
    }

    @Test func `a type that comes or goes is one change, without its members and conformances`() {
        let members = [Self.box, Self.symbol("method", "Box.map()", "func map()"), Self.side, Self.symbol("enum.case", "Side.left", "case left")]
        #expect(Self.changes(from: [], to: members).map(\.isBreaking) == [false, false])
        #expect(Self.changes(from: members, to: []).map(\.description) == ["struct Box of Box is gone", "enum Side of Box is gone"])
    }

    @Test func `a new type stands for its nested types' members, and not for a type whose name only starts the same`() {
        let later = [
            Self.box, Self.symbol("struct", "Box.Lid", "struct Lid"), Self.symbol("method", "Box.Lid.lift()", "func lift()"),
            Self.symbol("func", "Boxer()", "func Boxer()"),
        ]
        #expect(Self.changes(from: [], to: later).map(\.name) == ["Box", "Boxer()"])
    }

    @Test func `a lost conformance breaks, and one overload of two is changed alone`() {
        let one = Self.symbol("func", "f(_:)", "func f(_ a: Int)")
        let two = Self.symbol("func", "f(_:)", "func f(_ a: String)")
        let three = Self.symbol("func", "f(_:)", "func f(_ a: Bool)")
        let bare = Self.symbol("struct", "Box", "struct Box", ["Swift.Sendable"])
        let changes = Self.changes(from: [Self.box, one, two], to: [bare, three, one])
        #expect(changes.map(\.name) == ["Box: Swift.Equatable", "f(_:)"])
        #expect(changes.map(\.isBreaking) == [true, true])
        #expect(changes.last?.before == "func f(_ a: String)" && changes.last?.after == "func f(_ a: Bool)")
    }

    @Test func `a type that is frozen or no longer frozen breaks no caller, and a type that changes otherwise does`() {
        let frozen = Self.symbol("enum", "Side", "@frozen enum Side")
        #expect(Self.changes(from: [Self.side], to: [frozen]).map(\.isBreaking) == [false])
        #expect(Self.changes(from: [frozen], to: [Self.side]).map(\.isBreaking) == [false])
        #expect(Self.changes(from: [Self.side], to: [Self.symbol("enum", "Side", "@frozen enum Side<Value>")]).map(\.isBreaking) == [true])
    }

    static let raises: [(String?, String?, Bool)] = [
        ("macos 15.0", "macos 26.0", true), ("macos 26.0", "macos 15.0", false), (nil, "macos 26.0", true), ("macos 26.0", nil, false),
    ]

    @Test(arguments: raises)
    func `a raised platform breaks, and a lowered one does not`(before: String?, after: String?, breaks: Bool) {
        func manifest(_ platform: String?) -> [Census.Interface.Symbol] {
            let tools = Census.Interface.Symbol(module: Census.Interface.Entry.manifest, kind: Census.Interface.Entry.tools, name: "swift-tools-version", declaration: "6.4")
            guard let platform else { return [tools] }
            return [tools, .init(module: tools.module, kind: Census.Interface.Entry.platform, name: "macos", declaration: platform)]
        }
        #expect(Self.changes(from: manifest(before), to: manifest(after)).map(\.isBreaking) == [breaks])
    }
}
