public import Census
import Census_Inventory
public import Command
import Git
import JSON
import Tagged

extension Census.Server.CLI {
    public struct Comparison: Swift.Sendable, Command::Command.`Protocol` {
        public var database: Swift.String
        public var repository: Swift.String

        public init(database: Swift.String = "", repository: Swift.String = "") {
            self.database = database
            self.repository = repository
        }
    }
}

extension Census.Server.CLI.Comparison {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "comparison",
            abstract: "Print a thin fork at its baseline, before gutting, beside the same fork at its current head.",
            discussion: """
                Standard output gets a line with the repository, its baseline and its head, then one line per platform \
                with the result of its build and tests before and after, then one line per measure with its metric, \
                platform, suite, before and after. A side that was not measured is null or absent. The command fails \
                where the inventory states no baseline of the repository; census_state states one.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(
                \.database,
                name: .long(.literal("database")),
                placeholder: "url-or-file",
                help: .init(
                    abstract: "postgres://user@host:port/database, with the password in POSTGRES_PASSWORD, or the path of a SQLite file."
                ),
                environment: "CENSUS_DATABASE"
            )
            Command::Command.Option(
                \.repository,
                name: .long(.literal("repository")),
                placeholder: "owner/name",
                help: .init(abstract: "The fork.")
            )
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard !database.isEmpty else { throw .validationFailed(reason: "comparison needs --database, or CENSUS_DATABASE") }
        guard repository.split(separator: "/", omittingEmptySubsequences: false).count == 2 else {
            throw .validationFailed(reason: "comparison needs --repository as owner/name")
        }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let session = try await Census.Server.CLI.session(database)
            let found: Census.Comparison?
            do throws(Census.Server.Error) {
                found = try await session.comparison(of: .init(repository))
            } catch {
                await session.close()
                throw error
            }
            await session.close()
            guard let found else { throw .configuration("census's inventory states no baseline of \(repository)") }
            for line in Self.lines(of: found) { print(line.serialize()) }
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Comparison {
    static func lines(of comparison: Census.Comparison) -> [JSON] {
        let header = JSON.object([
            ("repository", .string(comparison.repository.underlying)),
            ("baseline", .string(comparison.baseline.rawValue)),
            ("head", comparison.head.map { .string($0.rawValue) } ?? .null),
        ])
        return [header] + comparison.builds.map(\.json) + comparison.measures.map(\.json)
    }
}
