public import JSON
import JSON_Macros
import Product_Macro

extension Census.RFC {
    @Coded
    @Memberwise
    public struct Answer: Hashable, Sendable {
        public let document: Census.RFC
        public let follows: Bool
        public let reason: String
    }
}

extension Census.RFC.Answer {
    public static func refusal(of answers: [Self]) -> String? {
        for answer in answers {
            if answer.reason.allSatisfy(\.isWhitespace) { return "states \(answer.document) as a later document without a reason" }
            if answer.reason.contains(where: \.isNewline) { return "states a reason for \(answer.document) that is more than one line" }
        }
        return Set(answers.map(\.document)).count == answers.count ? nil : "states a later document twice"
    }
}

extension Census.RFC.Answer: JSON.Coded {}
