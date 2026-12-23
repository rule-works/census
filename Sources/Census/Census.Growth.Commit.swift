public import Git
import GitHub_API
import Product_Macro

extension Census.Growth {
    @Memberwise
    public struct Commit: Hashable, Sendable {
        public let id: Git.Object.ID
        public let parents: [Git.Object.ID]
        public let targets: Set<String>
        public let issues: [Issue]
    }
}

extension Census.Growth.Commit {
    static func unread(in commit: Self) -> String? {
        if commit.issues.contains(where: { $0.state == .open }) { return nil }
        return commit.issues.first { $0.state == nil }?.issue.description
    }

    static func fault(of commit: Self) -> String? {
        guard commit.issues.allSatisfy({ $0.state == .closed }) else { return nil }
        let id = Census.Growth.short(commit.id)
        guard let closed = commit.issues.first else { return "commit \(id) names no issue" }
        return "commit \(id) names the closed issue \(closed.issue)"
    }
}
