public import Census
public import Command
import Product_Macro

extension Census.Server.CLI {
    /// `census controls`: judge the made-up package that must fail of each check and rule census decides.
    @Memberwise
    public struct Controls: Swift.Sendable, Command::Command.`Protocol` {}
}

extension Census.Server.CLI.Controls {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "controls",
            abstract: "Judge the made-up package that must fail of each check and rule census decides.",
            discussion: """
                One line for each check and readiness rule census decides from stored facts, "<name> measured" when its \
                made-up package fails for its stated reason and "<name> unmeasured" when it does not: its results then do \
                not count, and the sweep raises its alarm. It reads and writes nothing else.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {}
    }

    public static func lines(_ controls: Census.Controls = .made, settings: Swift.Bool = Census.Server.Settings.fails()) -> [Swift.String] {
        let checks = [(Census.Check.Kind.settings, settings)] + Census.Controls.kinds.map { ($0, controls.fails($0)) }
        let rules = Census.Controls.rules.map { ($0.rawValue.split(separator: " ").joined(separator: "-"), controls.fails($0)) }
        return (checks.map { ($0.description, $1) } + rules).map { name, holds in "\(name) \(holds ? "measured" : "unmeasured")" }
    }

    public mutating func run() async throws(Command::Command.Error) {
        for line in Self.lines() { print(line) }
    }
}
