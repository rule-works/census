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
            migrator.register("Census 1") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version1.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 2") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version2.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 3") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version3.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 4") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version4.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 5") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version5.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 6") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version6.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 7") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version7.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 8") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version8.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 9") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version9.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 10") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version10.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 11") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version11.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 12") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version12.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 13") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version13.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 14") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version14.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 15") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version15.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 16") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version16.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 17") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version17.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 18") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version18.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 19") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version19.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 20") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version20.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 21") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version21.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 22") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version22.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 23") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version23.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 24") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version24.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 25") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version25.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 26") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version26.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 27") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version27.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 28") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version28.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 29") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version29.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 30") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version30.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 31") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version31.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 32") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version32.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 33") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version33.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 34") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version34.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 35") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version35.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 36") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version36.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 37") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version37.statements {
                    _ = try connection.execute(statement.query)
                }
                try Census_Schema.Version37.fill(connection)
            }
            migrator.register("Census 38") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version38.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 39") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version39.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 40") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version40.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 41") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version41.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 42") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version42.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 43") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version43.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 44") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version44.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 45") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version45.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 46") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version46.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 47") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version47.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 48") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version48.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 49") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version49.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 50") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version50.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 51") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version51.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 52") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version52.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 53") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version53.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 54") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version54.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 55") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version55.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 56") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version56.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 57") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version57.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 58") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version58.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            migrator.register("Census 59") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                for statement in Census_Schema.Version59.statements {
                    _ = try connection.execute(statement.query)
                }
            }
            return migrator
        }
    }
#endif
