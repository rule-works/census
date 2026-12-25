#if Schema
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import SQL_Migrations

    public enum Census_Schema {}

    extension Census_Schema {
        public static func migrator<Database: ISO.`9075`.Database>(
            for database: Database.Type = Database.self
        ) -> SQL.Migrator<Database> {
            var migrator = SQL.Migrator<Database>()
            migrator.register("Census 59") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version59.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 60") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version60.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 61") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version61.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 62") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version62.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 63") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version63.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 64") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version64.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 65") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version65.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 66") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version66.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 67") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version67.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 68") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version68.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 69") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version69.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 70") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version70.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 71") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version71.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 72") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version72.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 73") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version73.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 74") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version74.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 75") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version75.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 76") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version76.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 77") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version77.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 78") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version78.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            return migrator
        }
    }
#endif
