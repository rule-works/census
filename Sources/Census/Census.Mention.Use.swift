public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Mention {
    @Coded
    public struct Use: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let package: String
        public let target: String
        public let file: String
        public let lines: [Cardinal]

        public init(repository: Census.Repository.ID, package: String, target: String, file: String, lines: [Cardinal]) {
            self.repository = repository
            self.package = package
            self.target = target
            self.file = file
            self.lines = lines
        }
    }
}

extension Census.Mention.Use: JSON.Coded {}
