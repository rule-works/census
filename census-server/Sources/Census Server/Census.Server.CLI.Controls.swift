public import Census
public import Command
import Product_Macro

extension Census.Server.CLI {
    /// `census controls`: judge the made-up package that must fail of each check census decides.
    @Memberwise
    public struct Controls: Swift.Sendable, Command::Command.`Protocol` {}
}

extension Census.Server.CLI.Controls {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "controls",
            abstract: "Judge the made-up package that must fail of each check census decides.",
            discussion: """
                One line for each check census decides from stored facts, "<check> measured" when its made-up package \
                fails for its stated reason and "<check> unmeasured" when it does not: the check's results then do not \
                count, and the sweep raises the alarm of that check. It reads and writes nothing else.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {}
    }

    public static func lines(_ controls: Census.Controls = .made, settings: Swift.Bool = Census.Server.Settings.fails()) -> [Swift.String] {
        ([(Census.Check.Kind.settings, settings)] + Census.Controls.kinds.map { ($0, controls.fails($0)) })
            .map { kind, holds in "\(kind) \(holds ? "measured" : "unmeasured")" }
    }

    public mutating func run() async throws(Command::Command.Error) {
        for line in Self.lines() { print(line) }
    }
}
