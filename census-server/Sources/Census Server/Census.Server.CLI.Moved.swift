public import Census
import Census_Refresh
public import Command
import File_System
import JSON
import Tagged

extension Census.Server.CLI {
    public struct Moved: Swift.Sendable, Command::Command.`Protocol` {
        public var heads: Swift.String
        public var held: Swift.String
        public var output: Swift.String

        public init(heads: Swift.String = "", held: Swift.String = "", output: Swift.String = "") {
            self.heads = heads
            self.held = held
            self.output = output
        }
    }
}

extension Census.Server.CLI.Moved {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "moved",
            abstract: "Name the repositories whose pushed head a census does not hold: those census read would read.",
            discussion: """
                --heads and --held are the files census read takes: the fleet's pushed heads, as `rule codes sweep \
                heads` writes them, and what the census answers when asked what it holds; without --held every \
                repository moved. Nothing is fetched and nothing is read of a repository. A repository that is held \
                and no longer pushed is not named. Standard output gets the names as {"repositories": \
                ["owner/name", …]}. With --output the lines count=<number> and names=["owner/name",…] are added to \
                that file, as GitHub's step outputs take them. A file that cannot be read, or is not of its form, \
                fails the command.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(
                \.heads,
                name: .long(.literal("heads")),
                placeholder: "file",
                help: .init(abstract: "The fleet's pushed heads, as rule codes sweep heads writes them.")
            )
            Command::Command.Option(
                \.held,
                name: .long(.literal("held")),
                placeholder: "file",
                help: .init(abstract: "What the census holds, as it answers; every repository moved without it.")
            )
            Command::Command.Option(
                \.output,
                name: .long(.literal("output")),
                placeholder: "file",
                help: .init(abstract: "A file of step outputs to add count and names to.")
            )
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard !heads.isEmpty else { throw .validationFailed(reason: "moved needs --heads") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let pushed = try await Census.Server.CLI.Read.pushed(heads).heads
            let moved = Census.Refresh.Held.moved(among: pushed, beyond: try await Census.Server.CLI.Read.holding(held))
            Census.Server.CLI.say("\(moved.count) of \(pushed.count) repositories moved")
            let names = JSON.array(moved.map { .string($0.underlying) })
            print(JSON.object([("repositories", names)]).serialize())
            guard !output.isEmpty else { return }
            let path = try Census.Server.CLI.path(output, option: "--output")
            let earlier = File.System.Stat.exists(at: path) ? try await Census.Server.CLI.Read.bytes(of: output, option: "--output") : []
            let lines = "count=\(moved.count)\nnames=\(names.serialize())\n"
            try await Census.Server.CLI.Read.write(earlier + Swift.Array(lines.utf8), to: output)
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}
