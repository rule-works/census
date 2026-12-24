import Census
import GitHub_API
import Package_Manager_Model
import Tagged
import Testing
import Text
import Version

@Suite struct `GitHub.API.Repository.Slug+Census Tests` {
    private func dependency(kind: Census.Dependency.Kind = .url, _ location: String) -> Census.Dependency {
        .init(package: "invented/swift-alpha-beta", identity: "swift-alpha", kind: kind, location: location)
    }

    @Test func `a URL dependency names its owner and repository, with or without the suffix`() {
        #expect(GitHub.API.Repository.Slug(dependency("https://github.com/invented/swift-alpha.git")) == GitHub.API.Repository.Slug("invented/swift-alpha"))
        #expect(GitHub.API.Repository.Slug(dependency("https://github.com/invented/swift-alpha"))?.description == "invented/swift-alpha")
    }

    @Test func `a URL dependency on another host names no repository of GitHub's`() {
        #expect(GitHub.API.Repository.Slug(dependency("https://invented.example/invented/swift-alpha.git")) == nil)
    }

    @Test func `a path dependency names no repository`() {
        #expect(GitHub.API.Repository.Slug(dependency(kind: .path, "/invented/invented/swift-alpha")) == nil)
    }

    @Test func `a location without an owner names no repository`() {
        #expect(GitHub.API.Repository.Slug(dependency("swift-alpha.git")) == nil)
    }
}
