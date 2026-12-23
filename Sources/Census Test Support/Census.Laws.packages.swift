#if Store && Rules
    public import Census
    import Census_Store
    public import ISO_9075_Call_Level_Interface
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func packages<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            let store = Census.Store(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            var bare = Case.invented(.control, "bare")
            bare.packages = []
            var broken = Case.invented(.atom, "broken")
            broken.packages = []
            broken.failures = [.init(package: package("broken"), reason: "the manifest does not evaluate")]
            let reading = Census.Run.Reading(name: "packages", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [bare, broken, Case.invented(.atom, "whole")])
            _ = try await store.ingest(reading)
            let ready = try await store.readiness(of: ["bare", "broken", "whole"].map { .init(package($0).underlying) }).map(\.isReady)
            let law = "a repository without a package misses nothing; one whose manifest does not evaluate and one with a package miss their checks"
            return ready == [true, false, false] ? [] : [.init(law: law, expected: "[true, false, false]", actual: "\(ready)")]
        }
    }
#endif
