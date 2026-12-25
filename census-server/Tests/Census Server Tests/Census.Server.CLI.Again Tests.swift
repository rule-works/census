import Census
import Command
import File_System
import File_System_Test_Support
import Testing

@testable import Census_Server

@Suite struct `Census.Server.CLI.Again Tests` {
    static func red(_ repository: String, _ kind: Census.Check.Kind, at head: String = "old", _ state: Census.Check.State = .red) -> Census.Server.CLI.Again.Measured {
        .init(repository: repository, head: head, kind: kind, state: state)
    }

    static func chosen(_ checks: [Census.Server.CLI.Again.Measured], pushed: Set<String> = ["stack/alpha", "stack/beta"]) -> [Census.Check.Kind: [String]] {
        .init(again: checks, heads: ["stack/alpha": "new", "stack/beta": "new"], pushed: pushed)
    }

    @Test(
        arguments: [
            (Census.Check.Kind.linuxRelease, Census.Check.Kind.linuxRelease),
            (.conformances, .linuxRelease),
            (.laws, .linuxRelease),
            (.coverage, .linuxRelease),
            (.allocations, .linuxRelease),
            (.validate, .linuxRelease),
            (.readme, .linuxRelease),
            (.interface, .linuxRelease),
            (.hidden, .linuxRelease),
            (.linuxDefault, .linuxDefault),
            (.windows, .windows),
            (.embedded, .embedded),
        ]
    )
    func `a red check of an older commit is run by the sweep of its platform`(_ kind: Census.Check.Kind, _ sweep: Census.Check.Kind) {
        #expect(Self.chosen([Self.red("Stack/Alpha", kind)]) == [sweep: ["Alpha"]])
    }

    @Test(arguments: [Census.Check.Kind.linux, .lint, .macos, .hops, .settings, .growth, .ios, .tvos, .watchos, .visionos])
    func `a check that a push measures, or a macOS runner, is not run again`(_ kind: Census.Check.Kind) {
        #expect(Self.chosen([Self.red("stack/alpha", kind)]).isEmpty)
    }

    @Test func `only a red check of an older commit of a repository pushed lately is run again`() {
        let checks = [
            Self.red("stack/alpha", .embedded, at: "new"),
            Self.red("stack/beta", .embedded, .green),
            Self.red("stack/gamma", .embedded),
        ]
        #expect(Self.chosen(checks, pushed: ["stack/alpha", "stack/beta", "stack/gamma"]).isEmpty)
        #expect(Self.chosen([Self.red("stack/alpha", .embedded)], pushed: ["stack/beta"]).isEmpty)
    }

    @Test func `many red checks of one repository name it once for each sweep`() {
        let checks = [Self.red("stack/beta", .coverage), Self.red("stack/beta", .conformances), Self.red("stack/alpha", .coverage), Self.red("stack/beta", .windows)]
        #expect(Self.chosen(checks) == [.linuxRelease: ["alpha", "beta"], .windows: ["beta"]])
    }

    @Test(.timeLimit(.minutes(1))) func `the command writes a line of names for each of the four sweeps`() async throws {
        try await File.Directory.temporary { scratch in
            let directory = scratch.path.string
            try File(File.Path("\(directory)/checks.json")).write.atomic(
                #"[{"repository":"stack/alpha","head":"old","kind":"coverage","state":"red"},{"repository":"stack/beta","head":"old","kind":"embedded","state":"red"},{"repository":"stack/beta","head":"old","kind":"unknown","state":"red"}]"#
            )
            try File(File.Path("\(directory)/held.json")).write.atomic(#"{"reader":3,"owners":["stack"],"heads":{"stack/alpha":"new","stack/beta":"new"}}"#)
            try File(File.Path("\(directory)/pushed.txt")).write.atomic("stack/alpha\nstack/beta\n")
            var command = Census.Server.CLI.Again(
                checks: "\(directory)/checks.json",
                held: "\(directory)/held.json",
                pushed: "\(directory)/pushed.txt",
                output: "\(directory)/output"
            )
            try command.validate()
            try await command.run()
            let written = String(decoding: try File(File.Path("\(directory)/output")).read.bytes().map(\.bitPattern), as: UTF8.self)
            #expect(written == "linux-release=alpha\nlinux-default=\nwindows=\nembedded=beta\n")
        }
    }
}
