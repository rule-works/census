import Census
import Census_Store
import Census_Test_Support
import Environment
import File_System
import File_System_Test_Support
import PostgreSQL
import PostgreSQL_SQL
import PostgreSQL_Test_Support
import SQLite
import SQLite_SQL
import Testing

@Suite(.timeLimit(.minutes(3))) struct `Census.Laws on a SQLite file` {
    @Test func `the store and its rules keep their laws`() async throws {
        try await File.Directory.temporary { scratch in
            let database = try SQLite.Database(path: File.Path("\(scratch.path.string)/census.sqlite"))
            #expect(try await Census.Laws.violations(of: database) == [])
            database.close()
        }
    }

    @Test func `a fork's baseline stands beside its current head`() async throws {
        try await File.Directory.temporary { scratch in
            let database = try SQLite.Database(path: File.Path("\(scratch.path.string)/census.sqlite"))
            #expect(try await Census.Laws.comparison(on: database) == [])
            database.close()
        }
    }

    @Test func `the rules keep each law, and leave no row`() async throws {
        try await File.Directory.temporary { scratch in
            let database = try SQLite.Database(path: File.Path("\(scratch.path.string)/census.sqlite"))
            try await Census.Store(database).install()
            for law in Census.Laws.Case.all {
                #expect(try await Census.Laws.violations(of: law, on: database) == [])
            }
            #expect(try await Census.Laws.namesakes(on: database) == [])
            #expect(try await Census.Laws.roles(on: database) == [])
            #expect(try await Census.Laws.interface(on: database) == [])
            #expect(try await Census.Laws.tagged(on: database) == [])
            #expect(try await Census.Laws.matches(on: database) == [])
            #expect(try await Census.Laws.reports(on: database) == [])
            #expect(try await Census.Laws.roles(on: database) == [])
            #expect(try await Census.Laws.interface(on: database) == [])
            #expect(try await Census.Laws.tagged(on: database) == [])
            #expect(try await Census.Laws.matches(on: database) == [])
            #expect(try await Census.Laws.reports(on: database) == [])
            #expect(try await Census.Laws.shapes(on: database) == [])
            #expect(try await Census.Laws.locks(on: database) == [])
            #expect(try await Census.Store(database).tally() == Census.Tally())
            database.close()
        }
    }
}

let postgreSQL = Environment.read("POSTGRES_HOST") != nil

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the store` {
    @Test func `the store and its rules keep their laws`() async throws {
        #expect(try await Census.Laws.violations(of: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `the rules of the use graph find their right cases and leave the wrong ones`() async throws {
        #expect(try await Census.Laws.usage(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the findings of a run` {
    @Test func `a store that migrates to findings held once answers as before`() async throws {
        #expect(try await Census.Laws.found(migrating: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `a store that migrates to files held once keeps its mentions`() async throws {
        #expect(try await Census.Laws.mentioned(migrating: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `a finding goes with the last run that has it`() async throws {
        let database = PostgreSQL.Test.Database.database
        try await Census.Store(database).install()
        #expect(try await Census.Laws.found(pruning: database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the exceptions` {
    @Test func `an excepted check passes only with an exception whose issue is open`() async throws {
        #expect(try await Census.Laws.exceptions(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `a kind of the root and glue to one peer are no parts apart`() async throws {
        try await Census.Store(PostgreSQL.Test.Database.database).install()
        #expect(try await Census.Laws.placed(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `an initializer, another target's member and a namespace link their parts`() async throws {
        try await Census.Store(PostgreSQL.Test.Database.database).install()
        #expect(try await Census.Laws.linked(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `PostgreSQL holds a repository that leaves the public listing as private`() async throws {
        #expect(try await Census.Laws.publicity(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `PostgreSQL changes one repository by its event, however often, late or out of order it arrives`() async throws {
        #expect(try await Census.Laws.noticed(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the packages` {
    @Test func `a check census decides counts only while its made-up package fails`() async throws {
        #expect(try await Census.Laws.controls(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `a repository without a package misses no check`() async throws {
        #expect(try await Census.Laws.packages(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the comparison` {
    @Test func `a fork's baseline stands beside its current head`() async throws {
        #expect(try await Census.Laws.comparison(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the later documents` {
    @Test func `the later documents of a package are found, answered and found again`() async throws {
        #expect(try await Census.Laws.later(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the speed` {
    @Test func `a fork's speed stands beside its original's, and its gaps are ranked`() async throws {
        #expect(try await Census.Laws.speed(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the evidence` {
    @Test func `readiness follows the exact inputs of each result, on PostgreSQL`() async throws {
        #expect(try await Census.Laws.standing(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `the present compiler, machine and check are stated, and each wait has its cause, on PostgreSQL`() async throws {
        #expect(try await Census.Laws.settings(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `a result passes only with evidence`() async throws {
        #expect(try await Census.Laws.evidence(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the measures` {
    @Test func `the measures give heights, hold verdicts and turn a repository red only after zero`() async throws {
        #expect(try await Census.Laws.measures(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: lint` {
    @Test func `a lint finding makes a repository red only once it was at zero`() async throws {
        #expect(try await Census.Laws.lint(on: PostgreSQL.Test.Database.database) == [])
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .serialized,
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: the rules` {
    @Test(arguments: Census.Laws.Case.all)
    func `the rules keep each law`(_ law: Census.Laws.Case) async throws {
        let database = PostgreSQL.Test.Database.database
        try await Census.Store(database).install()
        #expect(try await Census.Laws.violations(of: law, on: database) == [])
        #expect(try await Census.Store(database).tally() == Census.Tally())
    }

    @Test func `the namesakes keep their law`() async throws {
        let database = PostgreSQL.Test.Database.database
        try await Census.Store(database).install()
        #expect(try await Census.Laws.namesakes(on: database) == [])
        #expect(try await Census.Laws.roles(on: database) == [])
        #expect(try await Census.Laws.interface(on: database) == [])
        #expect(try await Census.Laws.tagged(on: database) == [])
        #expect(try await Census.Laws.matches(on: database) == [])
        #expect(try await Census.Laws.reports(on: database) == [])
        #expect(try await Census.Laws.shapes(on: database) == [])
        #expect(try await Census.Laws.locks(on: database) == [])
        #expect(try await Census.Store(database).tally() == Census.Tally())
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: growth` {
    @Test func `the sweep post's reads return no more rows when unrelated rows are added`() async throws {
        try await Census.Store(PostgreSQL.Test.Database.database).install()
        #expect(try await Census.Laws.growth(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `a server's requests are held with their budget, apart from a library's calls`() async throws {
        try await Census.Store(PostgreSQL.Test.Database.database).install()
        #expect(try await Census.Laws.requested(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `a sweep's sites replace a repository's sites, are kept without the key, and are read in pages`() async throws {
        #expect(try await Census.Laws.sites(on: PostgreSQL.Test.Database.database) == [])
    }

    @Test func `the allocation counts are listed in pages, with their totals and what is left`() async throws {
        #expect(try await Census.Laws.listed(on: PostgreSQL.Test.Database.database) == [])
    }
}
