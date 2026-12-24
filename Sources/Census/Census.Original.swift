public import Git
import Product_Macro
public import Tagged
public import Time

extension Census {
    @Memberwise
    public struct Original: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let baseline: Git.Object.ID
        public let platforms: [String]
        public let measured: [Census.Result]
    }
}

extension Census.Original {
    public static var retry: Int64 { 24 * 3600 }

    public var kinds: [Census.Check.Kind] { [Census.Check.Kind](original: self) }

    public func missing(at moment: Time.Instant) -> [Census.Check.Kind] {
        kinds.filter { kind in
            guard let held = measured.first(where: { $0.kind == kind }) else { return true }
            return !held.isSettled && held.at.seconds + Self.retry <= moment.seconds
        }
    }
}

extension [Census.Check.Kind] {
    init(original: Census.Original) {
        guard !original.platforms.isEmpty else {
            self = [.linux, .macos]
            return
        }
        let runners: [(platform: String, kind: Census.Check.Kind)] = [("linux", .linux), ("apple", .macos), ("windows", .windows)]
        self = runners.filter { original.platforms.contains($0.platform) }.map(\.kind)
    }
}

extension Census.Result {
    var isSettled: Bool {
        switch state {
        case .green, .red: unpassed != nil
        case .excepted, .empty, .offplatform: true
        case .notbuilt, .notrun: false
        }
    }
}
