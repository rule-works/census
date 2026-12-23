#if Reader
    import Census
    import Async_Fanout
    import Census_Reader
    import File_System
    import File_System_Test_Support
    import GitHub
    import Testing

    extension `Census.Reader Tests` {
        @Test func `a function named as a value or written by the package's macro is no part of its own`() async throws {
            try await File.Directory.temporary { scratch in
                let root = File.Directory(try Self.path("\(scratch.path.string)/fleet"))
                _ = try Self.fleet(under: root)
                try Self.repository(
                    .init(owner: "invented", name: "swift-gamma"),
                    holding: [
                        (
                            "Package.swift",
                            """
                            // swift-tools-version: 6.4
                            import CompilerPluginSupport
                            import PackageDescription

                            let package = Package(
                                name: "swift-gamma",
                                products: [.library(name: "Gamma", targets: ["Gamma"])],
                                dependencies: [.package(url: "https://github.com/invented/swift-beta.git", branch: "main")],
                                targets: [
                                    .target(name: "Gamma", dependencies: ["Gamma Macros", .product(name: "Beta", package: "swift-beta")]),
                                    .macro(name: "Gamma Macros"),
                                ]
                            )

                            """
                        ),
                        (
                            "Sources/Gamma/Gamma.swift",
                            """
                            import Beta

                            public struct Gamma {
                                public var value: Beta.Value
                                public var read: () -> Int { uptime }
                                public func shadowed(media: Int) -> Int { media }
                                public func local() -> Int {
                                    let idle = 1
                                    return idle
                                }
                            }

                            func uptime() -> Int { 1 }
                            func media() -> Int { 2 }
                            func idle() -> Int { 3 }
                            public func _written() {}
                            public func _unwritten() {}

                            """
                        ),
                        (
                            "Sources/Gamma Macros/Macros.swift",
                            "let expansion = \"Gamma::_written()\"\nlet other = \"Beta::_unwritten()\"\n"
                        ),
                    ],
                    under: root
                )
                let (reading, _) = try await Census.Reader.reading(
                    .init(root: root.path.string, output: "\(scratch.path.string)/output", fanout: .init(jobs: 2)),
                    name: "invented",
                    at: .init(secondsSinceUnixEpoch: 0)
                )
                let parts = reading.revisions.flatMap(\.parts).filter { $0.target == "Gamma" }.flatMap(\.parts).map(\.declarations)
                #expect(parts == [["Gamma", "uptime()"], ["_unwritten()"], ["idle()"], ["media()"]])
            }
        }
    }
#endif
