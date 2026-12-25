import Cardinal
import Census
import Testing

@Suite struct `Census.Repository.Statement Tests` {
    @Test func `the latest of tags is the newest major.minor.patch, without a leading v, pre-releases and other names skipped`() {
        #expect(Census.Repository.Statement.latest(of: ["v1.2.0", "1.10.0", "1.9.3", "2.0.0-beta.1", "latest"]) == "1.10.0")
        #expect(Census.Repository.Statement.latest(of: ["1.9.3", "v1.10.0"]) == "1.10.0")
        #expect(Census.Repository.Statement.latest(of: ["latest", "1.2", "2.0.0-rc.1"]) == nil)
        #expect(Census.Repository.Statement.latest(of: []) == nil)
    }

    @Test func `the accepted differences of a README are the items under its heading, each one line, and none without the heading`() {
        let readme = """
            # invented-fork

            - Not a difference.

            ## What differs from the upstream's package

            Some words first.

            - `first` does not exist.
              Use `second` instead.
            - The floor is Swift 6.4.

            ```swift
            - no item
            ```

            * A third, with a star.

            ## License

            - MIT
            """
        #expect(
            Census.Repository.Statement.differences(readme: readme) == [
                "`first` does not exist. Use `second` instead.", "The floor is Swift 6.4.", "A third, with a star.",
            ]
        )
        #expect(Census.Repository.Statement.differences(readme: "# invented\n\n## Accepted differences\n\nNone.\n") == [])
        #expect(Census.Repository.Statement.differences(readme: "# invented\n\n- An item.\n\n## License\n") == nil)
    }

    @Test func `a fallback of a README is kept apart from its accepted differences, and any other item is one`() {
        let readme = "## What differs from it\n\n- fallback `Box.parse`: a text in UTF-16, stack/box#7.\n- missing `Box.value`: a reason.\n- fallback without a name.\n"
        let stated = Census.Repository.Statement(differences: Census.Repository.Statement.differences(readme: readme))
        #expect(stated.differences == ["missing `Box.value`: a reason.", "fallback without a name."])
        #expect(stated.fallbacks == ["fallback `Box.parse`: a text in UTF-16, stack/box#7."])
        #expect(stated.listed == ["missing `Box.value`: a reason.", "fallback without a name.", "fallback `Box.parse`: a text in UTF-16, stack/box#7."])
        #expect(Census.Repository.Statement().listed == nil)
    }

    @Test func `a proof holds no more passing tests than tests`() {
        #expect(Census.Repository.Statement.Proof(tests: 3, passing: 3)?.passing == 3)
        #expect(Census.Repository.Statement.Proof(tests: 3, passing: 4) == nil)
    }
}
