import Cardinal
import Census
import Census_Server
import Testing

// An initializer's stated defaults are part of what it answers: each value built from only what has none holds each.
@Suite struct `Census.Defaults Tests` {
    @Test func `Census.Server.CLI.Burden states its defaults`() {
        let value = Census.Server.CLI.Burden()
        #expect(value.database.isEmpty)
        #expect(value.run == 0)
    }

    @Test func `Census.Server.CLI.Comparison states its defaults`() {
        let value = Census.Server.CLI.Comparison()
        #expect(value.database.isEmpty)
        #expect(value.repository.isEmpty)
    }

    @Test func `Census.Server.CLI.Fetch states its defaults`() {
        let value = Census.Server.CLI.Fetch()
        #expect(value.cache.isEmpty)
        #expect(value.control.isEmpty)
        #expect(value.accounts.isEmpty)
        #expect(value.roster.isEmpty)
        #expect(value.repositories.isEmpty)
        #expect(value.remote == "https://github.com/")
        #expect(value.jobs == 4)
    }

    @Test func `Census.Server.CLI.Findings states its defaults`() {
        let value = Census.Server.CLI.Findings()
        #expect(value.database.isEmpty)
        #expect(value.run == 0)
        #expect(value.rules.isEmpty)
    }

    @Test func `Census.Server.CLI.Fork states its defaults`() {
        let value = Census.Server.CLI.Fork()
        #expect(value.database.isEmpty)
        #expect(value.inventory.isEmpty)
        #expect(value.out.isEmpty)
        #expect(value.repository.isEmpty)
        #expect(value.readme.isEmpty)
        #expect(value.tests == -1)
        #expect(value.passing == -1)
    }

    @Test func `Census.Server.CLI.Ingest states its defaults`() {
        let value = Census.Server.CLI.Ingest()
        #expect(value.database.isEmpty)
        #expect(value.cache.isEmpty)
        #expect(value.root.isEmpty)
        #expect(value.tables.isEmpty)
        #expect(value.control.isEmpty)
        #expect(value.accounts.isEmpty)
        #expect(value.roster.isEmpty)
        #expect(value.repositories.isEmpty)
        #expect(value.remote == "https://github.com/")
        #expect(value.exclude.isEmpty)
        #expect(value.name.isEmpty)
        #expect(value.scratch.isEmpty)
        #expect(value.jobs == 4)
    }

    @Test func `Census.Server.CLI.Interface states its defaults`() {
        let value = Census.Server.CLI.Interface()
        #expect(value.repository.isEmpty)
        #expect(value.run.isEmpty)
        #expect(value.platform.isEmpty)
        #expect(value.out.isEmpty)
        #expect(value.checkout.isEmpty)
        #expect(value.tag.isEmpty)
    }

    @Test func `Census.Server.CLI.Kinds states its defaults`() {
        let value = Census.Server.CLI.Kinds()
        #expect(value.database.isEmpty)
        #expect(value.run == 0)
    }

    @Test func `Census.Server.CLI.Latest states its defaults`() {
        let value = Census.Server.CLI.Latest()
        #expect(value.database.isEmpty)
        #expect(value.inventory.isEmpty)
        #expect(value.out.isEmpty)
    }

    @Test func `Census.Server.CLI.Moved states its defaults`() {
        let value = Census.Server.CLI.Moved()
        #expect(value.heads.isEmpty)
        #expect(value.held.isEmpty)
        #expect(value.output.isEmpty)
    }

    @Test func `Census.Server.CLI.Namesakes states its defaults`() {
        let value = Census.Server.CLI.Namesakes()
        #expect(value.database.isEmpty)
        #expect(value.run == 0)
    }

    @Test func `Census.Server.CLI.Read states its defaults`() {
        let value = Census.Server.CLI.Read()
        #expect(value.cache.isEmpty)
        #expect(value.heads.isEmpty)
        #expect(value.held.isEmpty)
        #expect(value.at.isEmpty)
        #expect(value.out.isEmpty)
        #expect(value.documents == 10)
        #expect(value.remote == "https://github.com/")
        #expect(value.scratch.isEmpty)
        #expect(value.jobs == 4)
    }

    @Test func `Census.Server.CLI.Record states its defaults`() {
        let value = Census.Server.CLI.Record()
        #expect(value.platform.isEmpty)
        #expect(value.work.isEmpty)
        #expect(value.sweeps.isEmpty)
        #expect(value.run.isEmpty)
        #expect(value.started.isEmpty)
        #expect(value.rule.isEmpty)
        #expect(value.lintID.isEmpty)
        #expect(!value.probe)
        #expect(!value.baseline)
        #expect(!value.narrow)
        #expect(!value.partial)
    }

    @Test func `Census.Server.CLI.Report states its defaults`() {
        let value = Census.Server.CLI.Report()
        #expect(value.kind.isEmpty)
        #expect(value.repository.isEmpty)
        #expect(value.run.isEmpty)
        #expect(value.platform.isEmpty)
        #expect(value.out.isEmpty)
        #expect(value.checkout.isEmpty)
        #expect(value.lines.isEmpty)
        #expect(value.memory == nil)
        #expect(value.atOnce == nil)
    }

    @Test func `Census.Server.CLI.Roles states its defaults`() {
        let value = Census.Server.CLI.Roles()
        #expect(value.database.isEmpty)
        #expect(value.run == 0)
    }

    @Test func `Census.Server.CLI.Runs states its defaults`() {
        let value = Census.Server.CLI.Runs()
        #expect(value.database.isEmpty)
    }

    @Test func `Census.Server.CLI.Settings states its defaults`() {
        let value = Census.Server.CLI.Settings()
        #expect(value.work == "work")
        #expect(value.owner.isEmpty)
        #expect(value.slice == 0)
        #expect(value.slices == 1)
        #expect(value.only.isEmpty)
        #expect(value.also.isEmpty)
        #expect(!value.apply)
        #expect(value.organizations.isEmpty)
        #expect(value.inventory.isEmpty)
    }

    @Test func `Census.Server.CLI.Shapes states its defaults`() {
        let value = Census.Server.CLI.Shapes()
        #expect(value.database.isEmpty)
        #expect(value.run == 0)
    }

    @Test func `Census.Server.CLI.Tally states its defaults`() {
        let value = Census.Server.CLI.Tally()
        #expect(value.database.isEmpty)
    }

    @Test func `Census.Server.CLI.Trial states its defaults`() {
        let value = Census.Server.CLI.Trial()
        #expect(value.root.isEmpty)
        #expect(value.classes.isEmpty)
        #expect(value.out.isEmpty)
        #expect(value.scratch.isEmpty)
        #expect(value.jobs == 4)
    }

    @Test func `Census.Server.CLI.Worklist states its defaults`() {
        let value = Census.Server.CLI.Worklist()
        #expect(value.database.isEmpty)
        #expect(value.run == 0)
    }

    @Test func `Census.Server.Statements states its defaults`() {
        let value = Census.Server.Statements()
        #expect(value.time == .seconds(1))
        #expect(value.rows == 10_000)
    }
}
