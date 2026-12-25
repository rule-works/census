import Census
import Census_Inventory
import Census_Server
import Compiler
import Compiler_Symbol_Graph
import JSON
import Path
import Testing

@Suite struct `Census.Server.CLI.Interface Tests` {
    @Test func `a record holds each declared symbol by module and name, from its own target, without the conformances every type has`() throws {
        let box = Compiler.Symbol(identifier: "s:3BoxAAV", kind: "struct", components: ["Box"], declaration: "struct Box<Value>", location: "file:///box/Sources/Box/Box.swift")
        let map = Compiler.Symbol(
            identifier: "s:3BoxAAV3map",
            kind: "method",
            components: ["Box", "map()"],
            declaration: "func map()",
            requirements: ["Value: Equatable"],
            location: "file:///box/Sources/Box/Box.swift"
        )
        let exported = Compiler.Symbol(
            identifier: "s:7CarrierAAO",
            kind: "enum",
            components: ["Carrier"],
            declaration: "enum Carrier",
            location: "file:///box/.build/checkouts/carrier/Sources/Carrier/Carrier.swift"
        )
        let graph = Compiler.Symbol.Graph(
            module: "Box",
            symbols: [map, box, exported],
            relationships: [
                .init(kind: "conformsTo", source: "s:3BoxAAV", target: "s:s8SendableP", fallback: "Swift.Sendable", requirements: "Value: Sendable"),
                .init(kind: "conformsTo", source: "s:3BoxAAV", target: "s:s8CopyableP", fallback: "Swift.Copyable"),
            ]
        )
        let record = Census.Server.CLI.Interface.record(
            [graph],
            repository: "stack/box",
            head: "000000000000000000000000000000000000000a",
            platform: "linux",
            run: "https://invented.example/runs/1",
            started: "2026-01-02T04:05:06Z",
            directories: ["Box": "/box/Sources/Box"],
            platforms: [("macos", "26.0")],
            tools: "6.4"
        )
        let interface = try Census.Interface(parsing: Array(record.serialize().utf8))
        #expect(interface.symbols.map(\.name) == ["Box", "Box.map()", "macos", "swift-tools-version"])
        #expect(interface.symbols.map(\.declaration) == ["struct Box<Value>", "func map() where Value: Equatable", "macos 26.0", "6.4"])
        #expect(interface.symbols.map(\.conformances) == [["Swift.Sendable where Value: Sendable"], [], [], []])
        #expect(interface.modules == ["Box", "Package.swift"])
    }

    @Test func `a record names the version tag it was read at, and one of a head names none`() throws {
        func record(_ tag: Swift.String) throws -> (interface: Census.Interface, tag: Swift.String?) {
            let record = Census.Server.CLI.Interface.record(
                [],
                repository: "stack/box",
                head: Swift.String(repeating: "a", count: 40),
                platform: "linux",
                run: "https://invented.example/runs/1",
                started: "2026-01-02T04:05:06Z",
                tag: tag
            )
            return try Census.Interface.read(Array(record.serialize().utf8))
        }
        #expect(try record("0.1.0").tag == "0.1.0")
        #expect(try record("").tag == nil)
    }
}
