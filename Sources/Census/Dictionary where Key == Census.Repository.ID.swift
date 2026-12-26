public import Tagged

extension Dictionary where Key == Census.Repository.ID, Value == [Census.Readiness.Reason] {
    public init(refusing risen: [Census.Finding], cycles: [Census.Finding]) {
        self = [:]
        for finding in risen {
            self[finding.repository, default: []].append(.init(kind: .rule(finding.rule), state: .red, text: "red, \(finding.detail)"))
        }
        for finding in cycles {
            for member in finding.cycle {
                self[.init(member.underlying), default: []].append(.init(kind: .rule(finding.rule), state: .red, text: finding.detail))
            }
        }
    }
}
