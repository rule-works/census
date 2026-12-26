public import Census
import Environment
public import GitHub_API
import GitHub_API_HTTP_Client
public import HTTP
public import HTTP_Client
import HTTP_Router_Interface
import IETF_RFC_9110
import Process
import Tagged

extension Census.Server {
    public struct Token: Swift.Sendable {
        let value: Swift.String

        /// Whether the token was asked for the owner it is used for. A token that was not may serve another owner,
        /// and then GitHub lists only the public repositories of this one.
        let own: Swift.Bool

        init(_ value: Swift.String, own: Swift.Bool = false) {
            self.value = value
            self.own = own
        }
    }
}

extension Census.Server.Token {
    /// The token of `owner`: the one its own variable holds, as `MACOS_READ_RULE_WORKS` holds rule-works', else
    /// GH_TOKEN, else what `gh` answers when git asks it for a repository of `owner`, else what `gh auth token`
    /// prints.
    public static func read(for owner: GitHub.API.Owner.Login) throws(Census.Server.Error) -> Self {
        try read(for: owner, environment: { Environment.read($0) }, gh: { Self.gh($0, input: $1) })
    }

    static func read(
        for owner: GitHub.API.Owner.Login,
        environment: (Swift.String) -> Swift.String?,
        gh: (_ arguments: [Swift.String], _ input: Swift.String) -> Swift.String?
    ) throws(Census.Server.Error) -> Self {
        if let token = stated(for: owner, environment: environment) { return token }
        let request = "protocol=https\nhost=github.com\npath=\(owner.underlying)/.github\n\n"
        if let answer = gh(["auth", "git-credential", "get"], request) {
            for line in answer.split(separator: "\n") where line.hasPrefix("password=") {
                let value = line.dropFirst("password=".count)
                if !value.isEmpty { return .init(Swift.String(value), own: true) }
            }
        }
        if let answer = gh(["auth", "token"], "") {
            let value = answer.filter { !$0.isWhitespace }
            if !value.isEmpty { return .init(value) }
        }
        throw .configuration(
            "no GitHub token for \(owner.underlying): set GH_TOKEN, or install the GitHub command line and sign in with `gh auth login`"
        )
    }

    /// The token the environment states for `owner`: its own variable's, else GH_TOKEN's.
    static func stated(
        for owner: GitHub.API.Owner.Login,
        environment: (Swift.String) -> Swift.String? = { Environment.read($0) }
    ) -> Self? {
        if let token = environment(variable(of: owner)), !token.isEmpty { return .init(token, own: true) }
        if let token = environment("GH_TOKEN"), !token.isEmpty { return .init(token) }
        return nil
    }

    static func variable(of owner: GitHub.API.Owner.Login) -> Swift.String {
        "MACOS_READ_" + Swift.String(owner.underlying.uppercased().map { $0 == "-" || $0 == "." ? "_" : $0 })
    }

    private static func gh(_ arguments: [Swift.String], input: Swift.String) -> Swift.String? {
        let output: Process.Output
        do throws(Process.Error) {
            output = try Process.Spawn.run(
                .init(
                    executable: "gh",
                    arguments: arguments,
                    stdin: .bytes(Swift.Array(input.utf8)),
                    stdout: .pipe,
                    stderr: .pipe,
                    timeout: .seconds(30)
                )
            )
        } catch {
            return nil
        }
        guard output.status == .exited(code: 0), let bytes = output.stdout else { return nil }
        return Swift.String(decoding: bytes, as: Swift.UTF8.self)
    }
}

extension Census.Server.Token {
    public func api(over http: HTTP.Client) throws(Census.Server.Error) -> GitHub.API {
        do throws(IETF.RFC.`9110`.Field.Error) {
            return GitHub.API(over: try GitHub.client(token: value, agent: "census", version: "2022-11-28", over: http))
        } catch {
            throw .configuration("the GitHub token cannot be sent in a header")
        }
    }
}
