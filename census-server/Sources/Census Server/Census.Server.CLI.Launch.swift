public import Census
public import Command
import GitHub_API
import JSON
import Product_Macro
import Tagged
import Time

extension Census.Server.CLI {
    /// `census launch`: record that a product has had its public launch.
    @Memberwise
    public struct Launch: Swift.Sendable, Command::Command.`Protocol` {
        public var database: Swift.String = ""
        public var repository: Swift.String = ""
    }
}

extension Census.Server.CLI.Launch {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "launch",
            abstract: "Record that a product has had its public launch.",
            discussion: """
                This is the owner's command: no session runs it, and no tool of census's server does what it does. \
                --repository names a repository census states as a product; any other is refused. A product keeps the \
                instant of its first launch, so running it again changes nothing. One line goes to standard output: \
                {"repository":…,"at":…}, at in seconds since 1970.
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
            Command::Command.Option(\.repository, name: .long(.literal("repository")), placeholder: "owner/name", help: .init(abstract: "The product that has launched."))
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard !database.isEmpty else { throw .validationFailed(reason: "launch needs --database, or CENSUS_DATABASE") }
        guard Self.slug(repository) != nil else { throw .validationFailed(reason: "launch needs --repository owner/name") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        guard let slug = Self.slug(repository) else { throw .validationFailed(reason: "launch needs --repository owner/name") }
        do throws(Census.Server.Error) {
            let session = try await Census.Server.CLI.session(database)
            let launched: Time.Instant?
            do throws(Census.Server.Error) {
                launched = try await session.launch(slug, at: Census.Server.Clock.now())
            } catch {
                await session.close()
                throw error
            }
            await session.close()
            guard let launched else { throw .configuration("\(slug) is no repository census states as a product, so nothing was recorded") }
            print(JSON.object([("repository", .string("\(slug)")), ("at", .number(Int(clamping: launched.seconds)))]).serialize())
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }

    static func slug(_ text: Swift.String) -> GitHub.API.Repository.Slug? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else { return nil }
        return GitHub.API.Repository.Slug(owner: .init(Swift.String(parts[0])), name: .init(Swift.String(parts[1])))
    }
}
