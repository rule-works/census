#if Inventory
    import Census
    import Census_Inventory
    import GitHub_API
    import JSON
    import Testing

    @Suite struct `Census.Defaults Tests` {
        @Test func `Census.Inventory.Document states its defaults`() throws {
            let value = Census.Inventory.Document(reader: Census.Revision.Facts.version, tables: try .init(text: [:]))
            #expect(value.reading == nil)
            #expect(!value.apart)
        }

        @Test func `Census.Sweep.Work states its defaults`() {
            let value = Census.Sweep.Work(platform: "", run: "", started: "", finished: "", plan: .null, heads: [])
            #expect(!value.probe)
            #expect(!value.baseline)
            #expect(!value.narrow)
            #expect(!value.partial)
            #expect(value.rule.isEmpty)
            #expect(value.lintID.isEmpty)
            #expect(value.results.isEmpty)
            #expect(value.timings.isEmpty)
            #expect(value.toolchains.isEmpty)
            #expect(value.jobs.isEmpty)
            #expect(value.lint.isEmpty)
            #expect(value.allocations.isEmpty)
            #expect(value.validate.isEmpty)
            #expect(value.hops.isEmpty)
            #expect(value.hidden.isEmpty)
            #expect(value.readme.isEmpty)
            #expect(value.interface.isEmpty)
            #expect(value.coverage.isEmpty)
            #expect(value.conformances.isEmpty)
            #expect(value.laws.isEmpty)
            #expect(value.settings.isEmpty)
            #expect(value.expectations.isEmpty)
            #expect(value.measures.isEmpty)
        }
    }
#endif
