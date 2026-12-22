#if Inventory
    import Census
    import Census_Inventory
    import Git
    import GitHub
    import JSON
    import Testing

    @Suite struct `Census.Repository.Statement.Change Tests` {
        let alpha = GitHub.Repository.Slug(owner: "invented", name: "alpha")

        @Test func `a row names only the fields it holds`() throws {
            let row: JSON = .object([("repository", "invented/alpha"), ("platforms", .array(["linux"]))])
            let change = try Census.Repository.Statement.Change(row, of: alpha)
            #expect(change.named == [.platforms])
            #expect(Census.Repository.Statement(.init(class: .atom), changing: change) == .init(class: .atom, platforms: ["linux"]))
        }

        @Test func `a row that names the class as null or empty clears it`() throws {
            for value: JSON in [.null, .string("")] {
                let change = try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("class", value)]), of: alpha)
                #expect(change.named == [.class])
                #expect(Census.Repository.Statement(.init(class: .atom, platforms: ["linux"]), changing: change) == .init(platforms: ["linux"]))
            }
        }

        @Test func `a row states a baseline as a whole commit id, and null clears it`() throws {
            let text = "00000000000000000000000000000000000000ab"
            let commit = try #require(Git.Object.ID(rawValue: text))
            let change = try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("baseline", .string(text))]), of: alpha)
            #expect(change.named == [.baseline])
            let stated = Census.Repository.Statement(.init(class: .fork), changing: change)
            #expect(stated == .init(class: .fork, baseline: commit))
            let placement = Census.Placement(repository: alpha, visibility: .public, archived: false, statement: stated)
            #expect(String(JSON(placement)["baseline"]) == text)
            let cleared = try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("baseline", .null)]), of: alpha)
            #expect(Census.Repository.Statement(stated, changing: cleared) == .init(class: .fork))
            #expect(throws: Census.Inventory.Error.self) {
                try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("baseline", "1.0.0")]), of: alpha)
            }
        }

        @Test func `a row states whether a repository governs the fleet's work, and null clears it`() throws {
            for value in [true, false] {
                let change = try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("governs", .bool(value))]), of: alpha)
                #expect(change.named == [.governs])
                let stated = Census.Repository.Statement(.init(class: .atom), changing: change)
                #expect(stated == .init(class: .atom, governs: value))
                let placement = Census.Placement(repository: alpha, visibility: .public, archived: false, statement: stated)
                #expect(Bool(JSON(placement)["governs"]) == value)
                let cleared = try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("governs", .null)]), of: alpha)
                #expect(Census.Repository.Statement(stated, changing: cleared) == .init(class: .atom))
            }
            #expect(throws: Census.Inventory.Error.self) {
                try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("governs", "yes")]), of: alpha)
            }
        }

        @Test func `a row states the vendor and the clash apart, and null clears one`() throws {
            let change = try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("vendor", "Example"), ("clash", "Example's own SDK")]), of: alpha)
            #expect(change.named == [.vendor, .clash])
            let stated = Census.Repository.Statement(.init(class: .composition), changing: change)
            #expect(stated == .init(class: .composition, vendor: "Example", clash: "Example's own SDK"))
            let row = JSON(Census.Placement(repository: alpha, visibility: .public, archived: false, statement: stated))
            #expect(try Census.Repository.Statement(row, of: alpha) == stated)
            let cleared = try Census.Repository.Statement.Change(.object([("repository", "invented/alpha"), ("clash", .null)]), of: alpha)
            #expect(Census.Repository.Statement(stated, changing: cleared) == .init(class: .composition, vendor: "Example"))
        }

        @Test func `a row's upstream counts name the proof`() throws {
            let row: JSON = .object([("repository", "invented/alpha"), ("upstream-tests", .number(3)), ("upstream-passing", .number(2))])
            let change = try Census.Repository.Statement.Change(row, of: alpha)
            #expect(change.named == [.proof])
        }
    }
#endif
