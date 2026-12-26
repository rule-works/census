#if Reader && Store && Rules
    import Cardinal
    import Census
    import Package
    import Package_Graph_Syntax
    import Package_Manager_Model
    import Path
    import Tagged
    import Testing
    import Text
    import Version

    @testable import Census_Reader

    @Suite
    struct `Census.Reader.Walker Tests` {
        static func facts(_ source: Swift.String) -> Census.Reader.Facts {
            Census.Reader.Walker.facts(
                source: source,
                at: .init(package: "invented/swift-alpha", target: "Alpha", file: "Sources/Alpha/Alpha.swift")
            )
        }

        func paths(_ source: Swift.String) -> [Swift.String] {
            Self.facts(source).declarations.map(\.path.description)
        }

        func references(_ source: Swift.String) -> [Swift.String] {
            Self.facts(source).references.map {
                "\($0.from) \($0.written) \($0.position.rawValue)\($0.isGeneric ? " generic" : "")"
            }
        }

        @Test
        func `an == or a hash that the compiler would write by itself is told from one that compares less or otherwise`() {
            func read(_ source: Swift.String) -> [Swift.Bool?] {
                Self.facts(source).members.filter { $0.name == "==(_:_:)" || $0.name == "hash(into:)" }.map(\.isSynthesizable)
            }
            let written = """
                struct Pair: Hashable {
                    let first: Int
                    var second: Int
                    static var zero: Self { .init(first: 0, second: 0) }
                    var sum: Int { first + second }
                    static func == (lhs: Self, rhs: Self) -> Bool { lhs.first == rhs.first && lhs.second == rhs.second }
                    func hash(into hasher: inout Hasher) {
                        hasher.combine(first)
                        hasher.combine(self.second)
                    }
                }
                enum Failure: Error, Equatable {
                    case one(Int), two
                    static func == (lhs: Self, rhs: Self) -> Bool {
                        switch (lhs, rhs) {
                        case (.one(let l), .one(let r)): return l == r
                        case (.two, .two): return true
                        default: return false
                        }
                    }
                }
                """
            #expect(read(written) == [true, true, true])
            let otherwise = """
                struct Pair: Hashable {
                    let first: Int
                    let second: Int
                    static func == (lhs: Self, rhs: Self) -> Bool { lhs.first == rhs.first }
                    func hash(into hasher: inout Hasher) { hasher.combine(first) }
                }
                enum Failure: Error, Equatable {
                    case one(Int), two
                    static func == (lhs: Self, rhs: Self) -> Bool {
                        switch (lhs, rhs) {
                        case (.one, .one): return true
                        case (.two, .two): return true
                        default: return false
                        }
                    }
                }
                struct Name: Equatable {
                    let text: String
                    static func == (lhs: Self, rhs: Self) -> Bool { lhs.text.lowercased() == rhs.text.lowercased() }
                }
                extension Elsewhere: Equatable {
                    static func == (lhs: Self, rhs: Self) -> Bool { lhs.text == rhs.text }
                }
                """
            #expect(read(otherwise) == [false, false, false, false, nil])
            #expect(Self.facts("struct A { func f() {} }").members.map(\.isSynthesizable) == [nil])
        }

        @Test
        func `a generated file of a test target keeps its declarations and names, and none of its members or calls`() {
            let source = """
                // DO NOT EDIT.
                // swift-format-ignore-file
                import Alpha
                struct Message {
                    var first: Beta = Beta()
                    var second: Beta = Beta()
                    func encode() { encode() }
                }
                """
            let location = Census.Reader.Walker.Location(package: "invented/swift-alpha", target: "Alpha Tests", file: "Tests/Alpha Tests/message.pb.swift")
            let written = Census.Reader.Walker.facts(source: source, at: location)
            let fixture = Census.Reader.Walker.facts(source: source, at: location, inTest: true)
            #expect(!written.members.isEmpty)
            #expect(fixture.members.isEmpty && fixture.calls.isEmpty && fixture.passages.isEmpty)
            #expect(fixture.declarations == written.declarations)
            #expect(fixture.imports == written.imports)
            #expect(fixture.mentions == written.mentions)
            #expect(fixture.lines == written.lines)
            #expect(fixture.references.allSatisfy { $0.from.components.isEmpty && $0.member.isEmpty })
            #expect(Swift.Set(fixture.references.map(\.written)) == Swift.Set(written.references.map(\.written)))
            let byHand = source.replacing("DO NOT EDIT", with: "Written by hand")
            #expect(!Census.Reader.Walker.facts(source: byHand, at: location, inTest: true).members.isEmpty)
        }

        @Test
        func `every declaration and member, at any access level, holds its first and last line`() {
            let facts = Self.facts(
                """
                struct Sample {
                    private func run(
                        _ count: Int
                    ) -> Int {
                        count
                    }
                    @usableFromInline
                    var held: Int {
                        1
                    }
                }
                extension Sample {
                    fileprivate enum Choice {
                        case one
                    }
                }
                """
            )
            #expect(facts.declarations.map { "\($0.path) \($0.line.underlying)-\($0.lastLine.underlying)" } == ["Sample 1-11", "Sample.Choice 13-15"])
            #expect(facts.members.map { "\($0.name) \($0.line.underlying)-\($0.lastLine.underlying)" } == ["run(_:) 2-6", "held 7-10", "one 14-14"])
            #expect(facts.extensions.map { "\($0.line.underlying)-\($0.lastLine.underlying)" } == ["12-16"])
        }

        @Test
        func `a file wholly inside an if is gated by the first condition's names, not the negated ones, and reads every condition`() {
            let gated = Self.facts(
                """
                import Alpha
                #if Either && !Embedded
                    struct Reply {}
                #else
                    #if HTTP
                        struct Other {}
                    #endif
                #endif
                """
            )
            #expect(gated.gate == .gated(["Either"]))
            #expect(gated.conditions == ["Either", "Embedded", "HTTP"])
            #expect(Self.facts("import Alpha\n").gate == .none)
            #expect(Self.facts("struct Open {}\n#if Either\nstruct Reply {}\n#endif\n").gate == .open)
        }

        @Test
        func `a body holds logic unless it is empty, sugar or only assignments, and its references name its member`() {
            let facts = Self.facts(
                """
                struct Sample {
                    let value: Int
                    let run = { (count: Int) in count * 2 }
                    let constant = 1
                    init(value: Int) { self.value = value }
                    init() {}
                    var doubled: Int { value * 2 }
                    var label: Label { .init(self) }
                    func forwarded() -> Int { Self.doubled(self) }
                    static func reaches(_ host: Host) -> Bool {
                        func local() -> Kernel.Clock { Kernel.Clock() }
                        return host.isGlobal && local() != nil
                    }
                }
                """
            )
            #expect(
                facts.members.map { "\($0.name) \($0.hasLogic)" } == [
                    "value false", "run true", "constant false", "init(value:) false", "init() false", "doubled true",
                    "label false", "forwarded() false", "reaches(_:) true",
                ]
            )
            #expect(
                facts.references.filter { $0.written.description == "Kernel.Clock" }.map { "\($0.member) \($0.position.rawValue)" }
                    == ["reaches(_:) body", "reaches(_:) body"]
            )
            #expect(facts.references.filter { $0.written.description == "Host" }.map(\.member) == ["reaches(_:)"])
            #expect(facts.references.filter { $0.written.description == "Self" }.map(\.member) == ["forwarded()"])
        }

        @Test
        func `a type named where a body says what it throws is thrown, also in a do statement and a closure`() {
            let facts = Self.facts(
                """
                enum Secret {
                    static func text(_ make: () throws(Maker.Failure) -> Int) throws(Refusal) -> Int {
                        do throws(Kernel.Error) {
                            return try Kernel.random()
                        } catch {
                            throw .unavailable
                        }
                    }
                }
                """
            )
            #expect(
                facts.references.map { "\($0.written) \($0.position.rawValue)" }.sorted()
                    == ["Int parameter", "Int return", "Kernel body", "Kernel.Error thrown", "Maker.Failure thrown", "Refusal thrown"]
            )
        }

        @Test
        func `a body with logic of at least the copy size has a digest that renamed names and other literals keep, and a member's name changes`() {
            let facts = Self.facts(
                """
                enum Sample {
                    static func total(of values: [Int], above floor: Int) -> Int {
                        var sum = 0
                        for value in values where value > floor { sum += value * 2 }
                        if sum == 0 { return floor * 4 }
                        return sum > 100 ? sum - floor : sum + floor
                    }
                    static func count(of items: [Int], above limit: Int) -> Int {
                        var held = 7
                        for item in items where item > limit { held += item * 3 }
                        if held == 1 { return limit * 9 }
                        return held > 50 ? held - limit : held + limit
                    }
                    static func other(of values: [Int], above floor: Int) -> Int {
                        var sum = 0
                        for value in values where value < floor { sum += value * 2 }
                        if sum == 0 { return floor * 4 }
                        return sum > 100 ? sum - floor : sum + floor
                    }
                    static func short(_ value: Int) -> Int { value * 2 + 1 }
                    static func first(of values: [Int], above floor: Int) -> Int {
                        var sum = 0
                        for value in values.first where value > floor { sum += value * 2 }
                        if sum == 0 { return floor * 4 }
                        return sum > 100 ? sum - floor : sum + floor
                    }
                    static func last(of values: [Int], above floor: Int) -> Int {
                        var sum = 0
                        for value in values.last where value > floor { sum += value * 2 }
                        if sum == 0 { return floor * 4 }
                        return sum > 100 ? sum - floor : sum + floor
                    }
                }
                """
            )
            let digests = facts.members.map(\.digest.underlying)
            #expect(digests.count == 6)
            #expect(!digests[0].isEmpty && digests[0].utf8.count == 16)
            #expect(digests[0] == digests[1])
            #expect(digests[0] != digests[2])
            #expect(digests[3].isEmpty)
            #expect(!digests[4].isEmpty && digests[4] != digests[5])
        }

        @Test
        func `two bodies of one shape are a copy when bound names and the own type's name alone differ`() {
            func pair(_ first: Swift.String, _ second: Swift.String) -> (Swift.Bool, Swift.Bool) {
                let facts = Self.facts(
                    """
                    enum Sample {
                        static func first(_ value: Int, _ all: [Int]) -> Int {
                            var sum = value
                            for item in all where item > sum { sum += item * 2 }
                            if sum == 0 { return \(first) }
                            return sum > 100 ? sum - value : sum + value
                        }
                    }
                    enum Other {
                        static func second(_ limit: Int, _ items: [Int]) -> Int {
                            var held = limit
                            for entry in items where entry > held { held += entry * 2 }
                            if held == 0 { return \(second) }
                            return held > 100 ? held - limit : held + limit
                        }
                    }
                    """
                )
                let members = facts.members.filter { $0.kind == .func }
                #expect(!members[0].digest.underlying.isEmpty)
                return (members[0].digest == members[1].digest, members[0].words == members[1].words)
            }
            #expect(pair("make(value)", "make(limit)") == (true, true))
            #expect(pair("Sample.zero", "Other.zero") == (true, true))
            #expect(pair("Sample.Kernel.zero", "Other.Kernel.zero") == (true, true))
            #expect(pair("Byte.zero", "Tagged.zero") == (true, false))
            #expect(pair("make(\"Byte\")", "make(\"Tagged\")") == (true, false))
            #expect(pair("make(1)", "make(100)") == (true, false))
            #expect(pair("isPublic(value)", "isEffective(limit)") == (true, false))
            #expect(pair("make(of: value)", "make(by: limit)") == (true, false))
        }

        @Test
        func `a run of statements has a digest that renamed names, a longer name and another first or last line keep, and another word changes`() {
            let facts = Self.facts(
                """
                enum Sample {
                    static func first(_ request: Request) -> Int {
                        var attempt = request.body
                        attempt.count = 4
                        for value in attempt.values where value > 2 { attempt.count += value }
                        guard attempt.count < 90, attempt.isWhole else { return 0 }
                        return attempt.count
                    }
                    static func second(_ request: Request) -> Int {
                        print("begin")
                        var fallback = other
                        fallback.count = 4
                        for item in fallback.values where item > 2 { fallback.count += item }
                        guard fallback.count < 90, fallback.isWhole else { return 0 }
                        return fallback.count * 2
                    }
                    static func third(_ request: Request) -> Int {
                        var attempt = request.body
                        attempt.count = 5
                        for value in attempt.values where value < 2 { attempt.count += value }
                        guard attempt.count < 91, attempt.isWhole else { return 0 }
                        return attempt.count
                    }
                    static func list() -> Int {
                        var a: [Int] = []
                        var b: [Int] = []
                        var c: [Int] = []
                        var d: [Int] = []
                        return 1
                    }
                }
                """
            )
            func digests(_ name: Swift.String) -> Swift.Set<Swift.String> {
                Swift.Set(facts.passages.filter { $0.declaration.hasPrefix("Sample.\(name)") && $0.kind == .statements }.map(\.digest.underlying))
            }
            #expect(!digests("first").isEmpty)
            #expect(!digests("first").isDisjoint(with: digests("second")))
            #expect(digests("first").isDisjoint(with: digests("third")))
            #expect(digests("list").isEmpty)
        }

        @Test
        func `a long number with many digits that a body or a stored value writes in base 16 is read, and a round one is not`() {
            let facts = Self.facts(
                """
                enum Sample {
                    static let start: UInt64 = 0xCBF2_9CE4_8422_2325
                    static let mask: UInt32 = 0xFFFF_0000
                    static let small = 0x1f3d
                    static func step(_ value: UInt64) -> UInt64 { (value ^ 0x0009_E377_9B97_F4A7) &* 1_000_000_000 }
                }
                """
            )
            #expect(facts.passages.filter { $0.kind == .number }.map { "\($0.declaration) \($0.digest)" } == ["Sample.start cbf29ce484222325", "Sample.step(_:) 9e3779b97f4a7"])
        }

        @Test
        func `a stored property of a lock type is a lock, with the reason written at it`() {
            let facts = Self.facts(
                """
                import Synchronization
                let shared = NSLock()
                final class Holder {
                    // REASON: a synchronous callback reads the state.
                    private let state: Mutex<[Int]>
                    static let table = Lock<Int>(0)
                    var gate: Synchronization.Mutex<Int>?, count: Int
                    let turn = Async.Semaphore(capacity: 1)
                    let many = Async.Semaphore(capacity: 4)
                    let raw: UnsafeMutablePointer<os_unfair_lock_s>
                    let wait = Thread.Executor.Wait.Condvar()
                    let blocking: Synchronizer.Blocking.Gate
                    var computed: Mutex<Int> { state }
                    func run() { let local = Mutex(0) }
                }
                protocol Locked { var lock: Mutex<Int> { get } }
                """
            )
            #expect(
                facts.locks.map { "\($0.owner) \($0.name) \($0.type) \($0.line.underlying)" } == [
                    " shared NSLock 2", "Holder state Mutex 5", "Holder table Lock 6", "Holder gate Mutex 7",
                    "Holder turn Async.Semaphore 8", "Holder raw os_unfair_lock_s 10",
                    "Holder wait Thread.Executor.Wait.Condvar 11", "Holder blocking Synchronizer.Blocking.Gate 12",
                ]
            )
            #expect(facts.locks.map(\.reason).filter { !$0.isEmpty } == ["a synchronous callback reads the state."])
            #expect(Census.Lock.type(written: ["Thread", "Mutex"]) == "Kernel.Thread.Mutex")
            #expect(Census.Lock.type(written: ["Semaphore"], permits: "2") == nil)
            #expect(Census.Lock.type(written: ["Spin"]) == nil)
        }

        @Test
        func `the names a file writes are kept with their lines`() {
            let facts = Self.facts(
                """
                import Thread
                struct Owner: Executing {
                    func checkIsolated() {
                        let local = 1
                        _ = local
                        Thread.current.checkIsolated()
                        yield
                    }
                }
                """
            )
            let lines = Dictionary(uniqueKeysWithValues: facts.mentions.map { ($0.name, $0.lines.map(\.underlying)) })
            #expect(lines["checkIsolated"] == [3, 6])
            #expect(lines["Thread"] == [6])
            #expect(lines["Executing"] == [2])
            #expect(lines["current"] == [6])
            #expect(lines["yield"] == [7])
            #expect(lines["local"] == nil)
        }

        @Test
        func `a call keeps the type it names as written`() {
            let facts = Self.facts(
                """
                struct Sender {
                    func send(_ x: Int) {
                        _ = Data(x)
                        _ = Foundation.Date(x)
                        _ = Fields<Int>.init(x)
                        _ = .init(x)
                        _ = [Byte](x)
                    }
                }
                """
            )
            let types = facts.calls.filter { $0.name == "init(_:)" }.map(\.type)
            #expect(Set(types) == ["Data", "Foundation.Date", "Fields", ""])
        }

        @Test
        func `a call with trailing closures is named with their labels`() {
            let facts = Self.facts(
                """
                struct Wire {
                    func send(to demand: Int) async {
                        await source.drain(at: demand) { element in offer(element) }
                        await source.drain(at: demand) { element in offer(element) } ended: { close() }
                        source.map { $0 }
                        Task { close() }
                    }
                }
                """
            )
            let names = Set(facts.calls.map(\.name))
            #expect(names.isSuperset(of: ["drain(at:_:)", "drain(at:_:ended:)", "map(_:)", "Task(_:)"]))
        }

        @Test
        func `a type records whether it is frozen, whether it stays unfrozen, and its layout`() {
            let facts = Self.facts(
                """
                @frozen public struct Point<Scalar> {
                    public var x: Scalar
                    public let y: Swift.Int
                    public var sum: Int { 0 }
                    public static let zero = 0
                }
                // UNFROZEN: a registry that gains codes.
                public enum Code { case a, b(Int), c(value: String) }
                @_fixed_layout public enum Empty {}
                """
            )
            #expect(facts.declarations.map(\.isFrozen) == [true, false, true])
            #expect(facts.declarations.map(\.staysUnfrozen) == [false, true, false])
            #expect(facts.declarations.map(\.hasLayout) == [true, true, false])
            #expect(
                facts.declarations.map { $0.layout(of: facts.members) } == [
                    "x: $0, y: Int", "a, b(Int), c(value: String)", "",
                ]
            )
        }

        @Test
        func `an extension counts each struct, class, enum, actor, protocol and typealias it declares as nested`() {
            let facts = Self.facts(
                """
                extension Sample {
                    struct A {}
                    class B {}
                    enum C {}
                    actor D {}
                    protocol E {}
                    typealias F = Int
                    func g() {}
                    var h: Int { 1 }
                }
                """
            )
            #expect(facts.extensions.first?.nested == 6)
        }

        @Test
        func `nested types and types in extensions get their dotted path`() {
            let source = """
                enum Picture {
                    struct Encoded {
                        struct Pixel {}
                    }
                }
                extension Swift.String {
                    struct Counted {}
                }
                extension Picture.Encoded {
                    enum Channel { case red, green }
                }
                func make() {
                    struct Local {}
                }
                """
            #expect(
                paths(source) == [
                    "Picture", "Picture.Encoded", "Picture.Encoded.Pixel", "Swift.String.Counted",
                    "Picture.Encoded.Channel",
                ]
            )
            let facts = Self.facts(source)
            #expect(facts.declarations.map(\.isInExtension) == [false, false, false, true, true])
            #expect(facts.declarations.last?.cases == 2)
            #expect(facts.extensions.map(\.extended.description) == ["Swift.String", "Picture.Encoded"])
        }

        @Test
        func `a module selector keeps the type part and records the module`() {
            let source = """
                #if Byte
                extension Swift::String {
                    public struct Coder: Byte.Coding<Swift::String> {}
                }
                #endif
                """
            let facts = Self.facts(source)
            #expect(facts.declarations.count == 1)
            #expect(facts.declarations.first?.path == ["String", "Coder"])
            #expect(facts.declarations.first?.module == "Swift")
            #expect(facts.declarations.first?.condition == "Byte")
            #expect(facts.extensions.first?.module == "Swift")
            #expect(references(source).contains("String.Coder Swift::String generic_argument"))
        }

        @Test
        func `access, generic parameters, stored properties and inheritance`() {
            let source = """
                public extension Buffer {
                    struct Linear<Element: ~Copyable, Storage>: Sendable, Equatable {
                        var count: Int
                        let a, b: Element
                        var computed: Int { count }
                        var observed: Int = 0 { didSet {} }
                        static var shared: Int = 0
                    }
                    private struct Hidden {}
                }
                typealias Bytes = [UInt8]
                """
            let types = Self.facts(source).declarations
            #expect(types.map(\.access) == [.public, .private, .internal])
            #expect(types[0].generics == ["Element", "Storage"])
            #expect(types[0].stored == 4)
            #expect(types[0].inherits == ["Sendable", "Equatable"])
            #expect(types[0].cases == nil)
            #expect(types[2].kind == .typealias)
            #expect(types[2].aliased == "[UInt8]")
        }

        @Test
        func `reference positions`() {
            let source = """
                struct Holder<T>: Codable where T: Hashable {
                    var stored: Picture.Encoded.Pixel
                    var computed: Size { Size() }
                    func f(_ x: Point) -> Array<Pixel> {
                        let y = Picture.Color.red
                        return []
                    }
                    enum Shape { case circle(Radius) }
                    typealias Alias = Target.Kind
                    var generic: T
                }
                extension Picture.Encoded: Sendable {}
                """
            let found = references(source)
            #expect(found.contains("Holder Codable inheritance"))
            #expect(found.contains("Holder Hashable constraint"))
            #expect(found.contains("Holder T constraint generic"))
            #expect(found.contains("Holder Picture.Encoded.Pixel stored"))
            #expect(found.contains("Holder Size return"))
            #expect(found.contains("Holder Size body"))
            #expect(found.contains("Holder Point parameter"))
            #expect(found.contains("Holder Array return"))
            #expect(found.contains("Holder Pixel generic_argument"))
            #expect(found.contains("Holder Picture.Color body"))
            #expect(found.contains("Holder.Shape Radius case"))
            #expect(found.contains("Holder Target.Kind alias"))
            #expect(found.contains("Holder T stored generic"))
            #expect(found.contains(" Picture.Encoded extension"))
            #expect(found.contains("Picture.Encoded Sendable inheritance"))
            #expect(!found.contains("Holder Picture body"))
        }

        @Test
        func `imports with access, exported and condition`() {
            let source = """
                @_exported public import Byte
                internal import struct Swift.String
                #if canImport(Darwin)
                import Darwin
                #elseif os(Linux)
                import Glibc
                #endif
                """
            let imports = Self.facts(source).imports
            #expect(imports.map(\.module) == ["Byte", "Swift", "Darwin", "Glibc"])
            #expect(imports.map(\.access) == [.public, .internal, nil, nil])
            #expect(imports.map(\.isExported) == [true, false, false, false])
            #expect(imports[2].condition == "canImport(Darwin)")
            #expect(imports[3].condition == "!(canImport(Darwin)) && os(Linux)")
        }

        func members(_ source: Swift.String) -> [Swift.String] {
            Self.facts(source).members.map {
                "\($0.owner) \($0.kind) \($0.name) \($0.access)"
            }
        }

        @Test
        func `every member kind gets its reference name and its owner`() {
            let source = """
                struct Parser {
                    var count: Int
                    let a, b: Element
                    var computed: Swift.Int { count }
                    init(_ input: Input) {}
                    init?(named name: String, strict: Bool = false) {}
                    deinit {}
                    func parse(_ input: inout Input, from start: @escaping () -> Int, rest: Int...) -> Output? { nil }
                    func `repeat`() {}
                    subscript(index: Int) -> Element { a }
                    subscript(checked index: Int, _ other: Int) -> Element? { nil }
                    static func == (lhs: Self, rhs: Self) -> Bool { true }
                    enum Mode { case fast, slow(Int, limit: Double) }
                }
                protocol Shape {
                    associatedtype Unit
                    var area: Unit { get }
                    func scaled(by factor: Double) -> Self
                }
                func free(_ x: Int) {}
                let shared = 1
                """
            let facts = Self.facts(source)
            #expect(
                members(source) == [
                    "Parser var count internal", "Parser let a internal", "Parser let b internal",
                    "Parser var computed internal", "Parser init init(_:) internal",
                    "Parser init init(named:strict:) internal", "Parser func parse(_:from:rest:) internal",
                    "Parser func repeat() internal", "Parser subscript subscript(_:) internal",
                    "Parser subscript subscript(checked:_:) internal", "Parser func ==(_:_:) internal",
                    "Parser.Mode case fast internal", "Parser.Mode case slow internal",
                    "Shape var area internal", "Shape func scaled(by:) internal",
                    " func free(_:) internal", " let shared internal",
                ]
            )
            #expect(facts.members.map(\.isStored).prefix(4) == [true, true, true, false])
            #expect(facts.members.map(\.result).prefix(4) == ["Int", "Element", "Element", "Swift.Int"])
            #expect(facts.members[5].parameters == ["String", "Bool"])
            #expect(facts.members[6].parameters == ["inout Input", "@escaping () -> Int", "Int..."])
            #expect(facts.members[6].result == "Output?")
            #expect(facts.members[9].result == "Element?")
            #expect(facts.members[10].isStatic)
            #expect(facts.members[12].parameters == ["Int", "Double"])
            #expect(facts.members[13].isStored == false)
            #expect(facts.members.last?.isStored == true)
        }

        @Test
        func `a member takes the access of its extension, protocol or enum unless it writes its own`() {
            let source = """
                public extension Buffer {
                    func read() {}
                    internal func hidden() {}
                    struct Linear { var count: Int }
                }
                private extension Buffer {
                    func secret() {}
                }
                public protocol Source {
                    func next() -> Int
                }
                extension Source {
                    func twice() {}
                }
                public enum Mode {
                    case fast
                    var slow: Bool { false }
                    public private(set) static var current = 0
                }
                """
            let facts = Self.facts(source)
            #expect(
                members(source) == [
                    "Buffer func read() public", "Buffer func hidden() internal", "Buffer.Linear var count internal",
                    "Buffer func secret() fileprivate", "Source func next() public", "Source func twice() internal",
                    "Mode case fast public", "Mode var slow internal", "Mode var current public",
                ]
            )
            #expect(facts.members.map(\.isInExtension) == [true, true, false, true, false, true, false, false, false])
        }

        @Test
        func `static, mutating, async, throws, generics and condition`() {
            let source = """
                extension Stack {
                    #if os(Linux)
                    mutating func push<T, U: Sendable>(_ value: T, with other: U) async throws(Stack.Error) {}
                    #else
                    class func make() throws -> Self { fatalError() }
                    #endif
                    static var shared: Self { get async throws { fatalError() } }
                    var first: Int { mutating get { 0 } }
                    func each(_ body: (Int) throws -> Void) rethrows {}
                    subscript<K>(key: K) -> Int { get throws(Missing) { 0 } }
                    func pair() -> (
                        left: Int,
                        right: Int
                    ) { (0, 0) }
                }
                """
            let found = Self.facts(source).members
            #expect(found.map(\.name) == ["push(_:with:)", "make()", "shared", "first", "each(_:)", "subscript(_:)", "pair()"])
            #expect(found.map(\.isStatic) == [false, true, true, false, false, false, false])
            #expect(found.map(\.isMutating) == [true, false, false, true, false, false, false])
            #expect(found.map(\.isAsync) == [true, false, true, false, false, false, false])
            #expect(found.map(\.thrown) == ["Stack.Error", "throws", "throws", "", "rethrows", "Missing", ""])
            #expect(found.map(\.generics) == [["T", "U"], [], [], [], [], ["K"], []])
            #expect(found.map(\.condition) == ["os(Linux)", "!(os(Linux))", "", "", "", "", ""])
            #expect(found[4].parameters == ["(Int) throws -> Void"])
            #expect(found[6].result == "( left: Int, right: Int )")
            #expect(found.allSatisfy { !$0.isStored })
            #expect(found.map(\.line) == [3, 5, 7, 8, 9, 10, 11])
        }

        @Test
        func `members local to a body are left out`() {
            let source = """
                struct Outer {
                    func run() {
                        let local = 1
                        func helper() {}
                        struct Inner { var x: Int; func f() {} }
                        _ = { let captured = 2 }
                    }
                    var computed: Int {
                        let inside = 1
                        return inside
                    }
                    var observed: Int = 0 {
                        didSet { let old = oldValue }
                    }
                }
                """
            #expect(
                members(source) == ["Outer func run() internal", "Outer var computed internal", "Outer var observed internal"]
            )
            #expect(Self.facts(source).members.map(\.isStored) == [false, false, true])
        }

        @Test
        func `member uses are counted by the name the use site writes`() {
            let source = """
                func run() {
                    let x = buffer.count
                    buffer.append(1)
                    buffer.insert(2, at: 0)
                    buffer.insert(3, at: 1)
                    parse(input, from: start)
                    let mode: Mode = .fast
                    let other = Mode.slow(1, limit: 2)
                    show(.named("a"))
                    values.map { $0.count }
                    values.reduce(0) { $0 + $1 }
                    let f = buffer.remove(at:)
                    Swift.print(x)
                    `repeat`.`default`()
                    cast<Int>(x)
                    _ = Picture.Encoded.Pixel(1)
                    _ = self.storage?.first!.id
                }
                """
            let uses = Dictionary(uniqueKeysWithValues: Self.facts(source).uses.map { ($0.name, $0.count) })
            #expect(
                uses == [
                    "count": 2, "append(_:)": 1, "insert(_:at:)": 2, "parse(_:from:)": 1, "fast": 1,
                    "slow(_:limit:)": 1, "show(_:)": 1, "named(_:)": 1, "map()": 1, "reduce(_:)": 1,
                    "remove(at:)": 1, "print(_:)": 1, "default()": 1, "cast(_:)": 1, "storage": 1, "first": 1, "id": 1,
                ]
            )
        }

        @Test
        func `a body that only passes its parameters to one call records that call`() {
            let source = """
                extension Shim {
                    static func made(_ value: Int) -> Base { Base.make(value) }
                    static func built(at value: Int) throws -> Base { try Lower.Base(at: value) }
                    var shown: Base { Base.shown(self) }
                    static func kept(_ value: Int) -> Base { Base.make(value + 1) }
                    static func twice(_ value: Int) { Base.make(value); Base.make(value) }
                }
                """
            #expect(Self.facts(source).members.map(\.passes) == ["Base|make(_:)", "Lower.Base|init(at:)", "Base|shown(_:)", "", ""])
        }

        @Test
        func `a key path and a bare name in an extension count as uses, and the words of a string are kept apart`() {
            let source = """
                extension Shim {
                    func total() -> Int { count + items.map(\\.size).count }
                    func quoted() -> String { "x.expand()" }
                    func checked() -> Bool { [1].contains(where: isSpecial) }
                }
                """
            let facts = Self.facts(source)
            let uses = Set(facts.uses.map(\.name))
            #expect(uses.isSuperset(of: ["count", "size", "items"]))
            #expect(!uses.contains("expand"))
            #expect(facts.quoted.contains("expand"))
            #expect(facts.bare.contains("isSpecial"))
        }

        @Test
        func `a macro is declared at a path, as a type is`() {
            let source = """
                public enum Alpha {}
                @freestanding(expression) public macro beta<T>(_ value: T) -> T = #externalMacro(module: "AlphaMacros", type: "Beta")
                @attached(member) macro Gamma() = #externalMacro(module: "AlphaMacros", type: "Gamma")
                """
            let facts = Self.facts(source)
            #expect(facts.declarations.map(\.path.description) == ["Alpha", "beta", "Gamma"])
            #expect(facts.declarations.map(\.kind) == [.enum, .macro, .macro])
            #expect(facts.declarations.map(\.access) == [.public, .public, .internal])
            #expect(facts.declarations[1].generics == ["T"])
        }

        @Test
        func `a type in a constrained extension carries the extension's requirements`() {
            let source = """
                public struct Tagged<Tag, Value> {}
                extension Tagged where Tag == Alpha,   Value: Sendable {
                    public enum Failure {}
                    public typealias Raw = Value
                }
                extension Tagged {
                    public struct Plain {}
                }
                """
            let facts = Self.facts(source)
            #expect(facts.declarations.map(\.path.description) == ["Tagged", "Tagged.Failure", "Tagged.Raw", "Tagged.Plain"])
            #expect(facts.declarations.map(\.requirements) == ["", "Tag == Alpha, Value: Sendable", "Tag == Alpha, Value: Sendable", ""])
        }

        @Test
        func `a member records the name of each parameter inside its body, and each default as written`() {
            let source = """
                public struct Alpha {
                    public func move(to target: Int, by step: Int = 1, _ rest: String = "ab") {}
                    public init(value: Int) {}
                    public subscript(index position: Int) -> Int { position }
                }
                public enum Beta {
                    case gamma(Int, label: String = "none")
                }
                """
            let members = Self.facts(source).members.map { "\($0.name) \($0.names) \($0.defaults)" }
            #expect(
                members == [
                    #"move(to:by:_:) ["target", "step", "rest"] ["", "1", "\"ab\""]"#,
                    #"init(value:) ["value"] [""]"#,
                    #"subscript(index:) ["position"] [""]"#,
                    #"gamma ["_", "label"] ["", "\"none\""]"#,
                ]
            )
        }

        @Test
        func `a reference in a member's head or body carries that member's name`() {
            let source = """
                public struct Alpha {
                    public func move(to target: Beta) -> Gamma { fatalError() }
                    public var delta: Delta
                    func body() { let epsilon: Epsilon = .init() }
                }
                """
            let references = Self.facts(source).references
                .filter { ["Beta", "Gamma", "Delta", "Epsilon"].contains($0.written.description) }
                .map { "\($0.written) \($0.position.rawValue) \($0.member)" }
            #expect(references == ["Beta parameter move(to:)", "Gamma return move(to:)", "Delta stored delta", "Epsilon body body()"])
        }

        @Test
        func `a name a body uses is a call from its declaration and member, and a type inside an extended array is its argument`() {
            let facts = Self.facts(
                """
                enum Alpha {}
                extension [Alpha] {
                    func first() -> Int { helper(1, by: Self.rank) + $flag.count + [Alpha](copying: 1).count }
                }
                let flag = [1]
                func helper(_ value: Int, by step: Int) -> Int { value }
                """
            )
            let calls = facts.calls.map { "\($0.from) \($0.member) \($0.name)" }
            #expect(calls.contains("[Alpha] first() helper(_:by:)"))
            #expect(calls.contains("[Alpha] first() rank"))
            #expect(calls.contains("[Alpha] first() flag"))
            #expect(calls.contains("[Alpha] first() count"))
            #expect(calls.contains("[Alpha] first() init(copying:)"))
            #expect(calls.contains(" helper(_:by:) value"))
            let alpha = facts.references.filter { $0.written.description == "Alpha" }.map { "\($0.from) \($0.position.rawValue)" }
            #expect(alpha == ["[Alpha] generic_argument", "[Alpha] body"])
        }

        @Test
        func `a body that only writes a value with words out, and a let of a literal, are told apart from logic`() {
            let source = """
                extension Server {
                    public static let flags = "SERVER_FLAGS"
                    static let pages = [1, 2]
                    static let standard = Backoff(first: 1)
                    static var allowance: Query { HTTP.Query.Field<Cardinal>.Optional("allowance") }
                    static var configuration: Configuration { .init(name: "server", abstract: "Serve.") }
                    static var statements: [Expression] { [#sql("DROP TABLE a", as: Void.self), #sql("DROP TABLE b", as: Void.self)] }
                    static func moving(_ id: String) -> Expression { #sql("DELETE FROM a WHERE id = \\(bind: id)", as: Void.self) }
                    static func shown(_ path: String) -> String { path.hasPrefix("/v2/") ? "/v2/…" : path }
                    static func refused(_ error: Error) -> Response { Response(status: error == .bad ? .bad : .gone, header: "no-store") }
                    static func said(_ text: String) -> Output { Output.error("server: \\(text)") }
                    static func scratch(_ at: Int) -> String { "\\(Environment.read("TMPDIR") ?? "/tmp")/server-\\(at)" }
                    static func empty() -> Response { Response(status: .gone) }
                    static func bearer(_ request: Request) -> String? {
                        guard let value = request.headers["Authorization"] else { return nil }
                        return value
                    }
                }
                """
            let found = Self.facts(source).members
            #expect(found.filter(\.isLiteral).map(\.name) == ["flags"])
            #expect(found.filter(\.isWrittenOut).map(\.name) == ["allowance", "configuration", "statements", "moving(_:)", "said(_:)"])
        }
    }
#endif
