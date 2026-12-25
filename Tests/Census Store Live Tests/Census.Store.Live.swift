#if Store
    import Census_Schema
    import Environment
    import ISO_9075_3
    import PostgreSQL
    import PostgreSQL_Migrations
    import PostgreSQL_SQL
    import PostgreSQL_Test_Support
    import SQL

    let postgreSQL = Environment.read("POSTGRES_HOST") != nil

    enum Live {
        static func installed() async throws -> PostgreSQL.Database {
            let schemas = PostgreSQL.Schemas([.init("census", Census_Schema.migrator())])
            var configuration = PostgreSQL.Test.Database.database.configuration
            configuration.schemas = schemas.path
            let database = try PostgreSQL.Database(configuration: configuration)
            try await schemas.install(on: database)
            return database
        }

        static func texts(_ statement: ISO.`9075`.`2`.Fragment, on database: PostgreSQL.Database) async throws -> [Swift.String] {
            let values = try await database.read { connection in
                try connection.fetchAll(statement) { row throws(ISO.`9075`.`3`.Error) in try row.value(at: 0) }
            }
            return values.compactMap { value in if case .text(let text) = value { text } else { nil } }
        }
    }
#endif
