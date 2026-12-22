import Census
import Census_Server
import Command
import File_System
import File_System_Test_Support
import Testing

@Suite struct `Census.Server.CLI.Moved Tests` {
    static let held = #"{"reader":3,"owners":["stack"],"heads":{"stack/alpha":"a","stack/beta":"b"}}"#

    @Test(
        .timeLimit(.minutes(1)),
        arguments: [
            ("nothing", ["Alpha": "a", "beta": "b"], "count=0\nnames=[]\n"),
            ("one moved", ["alpha": "a", "beta": "c"], "count=1\nnames=[\"stack/beta\"]\n"),
            ("one new", ["alpha": "a", "beta": "b", "gamma": "d"], "count=1\nnames=[\"stack/gamma\"]\n"),
            ("one gone", ["alpha": "a"], "count=0\nnames=[]\n"),
        ]
    )
    func `the repositories whose pushed head is not held are named`(_ name: String, _ pushed: [String: String], _ expected: String) async throws {
        try await File.Directory.temporary { scratch in
            let outputs = try await Self.outputs(pushed, held: Self.held, in: scratch.path.string)
            #expect(outputs == expected)
        }
    }

    @Test(.timeLimit(.minutes(1))) func `without what is held every repository moved, and earlier outputs stay`() async throws {
        try await File.Directory.temporary { scratch in
            try File(File.Path("\(scratch.path.string)/output")).write.atomic("started=now\n")
            let outputs = try await Self.outputs(["alpha": "a", "beta": "b"], held: nil, in: scratch.path.string)
            #expect(outputs == "started=now\ncount=2\nnames=[\"stack/alpha\",\"stack/beta\"]\n")
        }
    }

    @Test(.timeLimit(.minutes(1))) func `an answer that is not what a census holds fails the command`() async throws {
        try await File.Directory.temporary { scratch in
            await #expect(throws: Command::Command.Error.self) { () async throws in
                _ = try await Self.outputs(["alpha": "a"], held: #"{"error":"unavailable"}"#, in: scratch.path.string)
            }
        }
    }

    static func outputs(_ pushed: [String: String], held: String?, in directory: String) async throws -> String {
        let heads = pushed.map { #"{"name":"\#($0.key)","owner":"stack","sha":"\#($0.value)"}"# }
        try File(File.Path("\(directory)/heads.json")).write.atomic("[\(heads.joined(separator: ","))]")
        if let held { try File(File.Path("\(directory)/held.json")).write.atomic(held) }
        var command = Census.Server.CLI.Moved(
            heads: "\(directory)/heads.json",
            held: held == nil ? "" : "\(directory)/held.json",
            output: "\(directory)/output"
        )
        try command.validate()
        try await command.run()
        return String(decoding: try File(File.Path("\(directory)/output")).read.bytes().map(\.bitPattern), as: UTF8.self)
    }
}
