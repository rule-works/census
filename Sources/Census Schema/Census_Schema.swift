#if Schema
    public import ISO_9075_3
    public import SQL
    public import SQL_Migrations

    public enum Census_Schema {}

    extension Census_Schema {
        public static func migrator<Database: ISO.`9075`.`3`.Database>(
            for database: Database.Type = Database.self
        ) -> SQL.Migrator<Database> {
            var migrator = SQL.Migrator<Database>()
            migrator.register("Census 59", statements: Census_Schema.Version59.statements)
            migrator.register("Census 60", statements: Census_Schema.Version60.statements)
            migrator.register("Census 61", statements: Census_Schema.Version61.statements)
            migrator.register("Census 62", statements: Census_Schema.Version62.statements)
            migrator.register("Census 63", statements: Census_Schema.Version63.statements)
            migrator.register("Census 64", statements: Census_Schema.Version64.statements)
            migrator.register("Census 65", statements: Census_Schema.Version65.statements)
            migrator.register("Census 66", statements: Census_Schema.Version66.statements)
            migrator.register("Census 67", statements: Census_Schema.Version67.statements)
            migrator.register("Census 68", statements: Census_Schema.Version68.statements)
            migrator.register("Census 69", statements: Census_Schema.Version69.statements)
            migrator.register("Census 70", statements: Census_Schema.Version70.statements)
            migrator.register("Census 71", statements: Census_Schema.Version71.statements)
            migrator.register("Census 72", statements: Census_Schema.Version72.statements)
            migrator.register("Census 73", statements: Census_Schema.Version73.statements)
            migrator.register("Census 74", statements: Census_Schema.Version74.statements)
            migrator.register("Census 75", statements: Census_Schema.Version75.statements)
            migrator.register("Census 76", statements: Census_Schema.Version76.statements)
            migrator.register("Census 77", statements: Census_Schema.Version77.statements)
            migrator.register("Census 78", statements: Census_Schema.Version78.statements)
            migrator.register("Census 79", statements: Census_Schema.Version79.statements)
            migrator.register("Census 80", statements: Census_Schema.Version80.statements)
            migrator.register("Census 81", statements: Census_Schema.Version81.statements)
            migrator.register("Census 82", statements: Census_Schema.Version82.statements)
            migrator.register("Census 83", statements: Census_Schema.Version83.statements)
            return migrator
        }
    }
#endif
