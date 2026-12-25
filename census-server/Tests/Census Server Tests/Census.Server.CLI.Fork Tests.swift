import Cardinal
import Census
import Census_Inventory
import Census_Server
import GitHub_API
import JSON
import Tagged
import Testing
import Time

@Suite struct `Census.Server.CLI.Fork Tests` {
    @Test func `a fork is stated with the counts of its test run and the differences of its README, and nothing else`() throws {
        let document = try JSON.parse(
            """
            {"owners":["stack-forks","stack"],"placement":[
            {"repository":"stack-forks/outside-alpha","owner":"stack-forks","visibility":"public","archived":false,"class":"fork",
            "upstream":"https://github.com/outside/alpha","matches":"1.0.0","organization":"stack-forks","differences":["An old one."]},
            {"repository":"stack/alpha","owner":"stack","visibility":"public","archived":false,"class":"atom"}]}
            """
        )
        let held = try Census.Server.Placement.held(document, from: "invented")
        #expect(Census.Server.CLI.Fork.fork("stack/alpha", among: held) == nil)
        let fork = try #require(Census.Server.CLI.Fork.fork("Stack-Forks/Outside-Alpha", among: held))
        let readme = "# outside-alpha\n\n## What differs from the upstream\n\n- `first` does not exist.\n- fallback `Box.parse`: UTF-16, stack/box#7\n"
        let stated = Census.Server.CLI.Fork.stating(tests: 12, passing: 11, readme: readme, of: fork)
        #expect(stated.statement == .init(proof: .init(tests: 12, passing: 11), differences: ["`first` does not exist."], fallbacks: ["fallback `Box.parse`: UTF-16, stack/box#7"]))
        let none = Census.Server.CLI.Fork.stating(tests: -1, passing: -1, readme: "# outside-alpha\n", of: fork)
        #expect(none.statement == .init())
    }
}
