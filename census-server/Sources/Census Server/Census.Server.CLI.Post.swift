import Byte
public import Census
import Census_Refresh
public import Command
import Environment
import File_System
import GitHub_API
import GitHub_API_Identity
import HTTP
import HTTP_Client
import HTTP_Client_Network
import IETF_RFC_3986
import IETF_RFC_9110
import JSON

extension Census.Server.CLI {
    public struct Post: Swift.Sendable, Command::Command.`Protocol` {
        public var kind: Swift.String
        public var census: Swift.String
        public var strict: Swift.Bool
        public var waits: Swift.String
        public var platform: Swift.String
        public var started: Swift.String
        public var run: Swift.String
        public var files: [Swift.String]

        public init(
            kind: Swift.String = "sweep",
            census: Swift.String = "",
            strict: Swift.Bool = false,
            waits: Swift.String = "30,60,120,180,240",
            platform: Swift.String = "",
            started: Swift.String = "",
            run: Swift.String = "",
            files: [Swift.String] = []
        ) {
            self.kind = kind
            self.census = census
            self.strict = strict
            self.waits = waits
            self.platform = platform
            self.started = started
            self.run = run
            self.files = files
        }
    }
}

extension Census.Server.CLI.Post {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "post",
            abstract: "Send sweep records, harness records, reader documents or listings to a census, each with the identity token of its workflow run or signed with a secret.",
            discussion: """
                --kind sweep sends each record to <census>/sweeps, oldest first as given, and leaves out a probe's or a \
                partial sweep's record (under records/<platform>-probe or -partial): the census does not hold one. \
                --kind plan sends the plan of a sweep that starts to <census>/sweeps/plans: each file is a plan.json of \
                `rule codes sweep plan`, sent as its parts' ids and tested repositories with --platform, --started and --run. \
                --kind harness sends each record of the harness to <census>/harness. \
                --kind reading sends each document of census read to <census>, which stores it as a run. --kind placement \
                sends each listing of census place to <census>/placement. --kind interface sends each record of census \
                interface to <census>/interface. --kind coverage, conformances, unused, tests, growth and requests send each record of census \
                report of that kind to <census>/coverage, <census>/conformances, <census>/unused, <census>/tests, <census>/growth and <census>/requests. \
                --kind speed sends each report of rule codes fork eval, with the address of its run as run and the time it started as started, to <census>/speed. In a \
                workflow each file goes with the token GitHub gives the job, for which the job needs the permission \
                id-token: write; the token's audience is the census's scheme and host. Where CENSUS_READING_SECRET is \
                set, each body is also signed with it in X-Hub-Signature-256, by which a census takes a listing sent by \
                hand. A record the census does not take is a warning \
                and the command ends well, so that a sweep never fails on its post; with --strict, and always for \
                documents and listings, the command fails when one was not taken or there is neither a token nor a secret. One line per file goes to \
                standard output, then the counts. A file is sent again while the census does not answer or answers \
                401, 429 or a 5xx, after each wait of --waits in turn; another answer is not tried again. A sweep \
                record that was not taken with --strict ends with how to post it again with the workflow sweep-post. \
                A file named with a final slash is a folder: its .json files are sent in the order of their names, and \
                a folder that does not exist sends none. A file named with * or ? is a pattern: each part of its path \
                between slashes matches the names of that folder, * any run of characters and ? one; the files it \
                matches are sent in the order of their own names, whatever their folder, and a pattern that matches \
                nothing sends none.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(
                \.kind,
                name: .long(.literal("kind")),
                placeholder: "sweep|plan|harness|reading|placement|interface|coverage|conformances|unused|tests|growth|requests|speed",
                help: .init(abstract: "What the files are.")
            )
            Command::Command.Option(\.census, name: .long(.literal("census")), placeholder: "address", help: .init(abstract: "The census's hook; <CENSUS_SITE>/hooks/census when not given."))
            Command::Command.Flag(\.strict, name: .long(.literal("strict")), help: .init(abstract: "Fail when a record was not taken."))
            Command::Command.Option(\.waits, name: .long(.literal("waits")), placeholder: "seconds,...", help: .init(abstract: "The seconds waited before each next try of a file, comma-separated."))
            Command::Command.Option(\.platform, name: .long(.literal("platform")), placeholder: "name", help: .init(abstract: "With --kind plan: the sweep's platform, such as linux."))
            Command::Command.Option(\.started, name: .long(.literal("started")), placeholder: "time", help: .init(abstract: "With --kind plan: when the sweep started, in RFC 3339."))
            Command::Command.Option(\.run, name: .long(.literal("run")), placeholder: "address", help: .init(abstract: "With --kind plan: the address of the workflow run."))
            Command::Command.Positional.Many(
                \.files,
                name: "files",
                placeholder: "file",
                help: .init(abstract: "The records or documents, in the order they are sent; a name with a final slash is a folder of them, one with * or ? a pattern.")
            )
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        if census.isEmpty { census = Census.Server.CLI.site("hooks/census") }
        guard !census.isEmpty else { throw .validationFailed(reason: "post needs --census or CENSUS_SITE") }
        guard ["sweep", "plan", "harness", "reading", "placement", "interface", "speed"].contains(kind) || Census.Server.CLI.Report.kinds.contains(kind) else {
            throw .validationFailed(reason: "--kind is sweep, plan, harness, reading, placement, interface, coverage, conformances, unused, tests, growth, requests or speed")
        }
        guard kind != "plan" || (!platform.isEmpty && !started.isEmpty && !run.isEmpty) else {
            throw .validationFailed(reason: "--kind plan needs --platform, --started and --run")
        }
        guard Self.pauses(waits) != nil else { throw .validationFailed(reason: "--waits is whole seconds, comma-separated") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        let sweep = kind == "sweep"
        let strict = self.strict || kind == "reading" || kind == "placement" || kind == "interface" || kind == "speed" || Census.Server.CLI.Report.kinds.contains(kind)
        let request = Self.request()
        let secret = Environment.read("CENSUS_READING_SECRET").flatMap { $0.isEmpty ? nil : $0 }
        guard request != nil || secret != nil else {
            Census.Server.CLI.say("::warning::no identity token (permissions: id-token: write) and no CENSUS_READING_SECRET: nothing is posted")
            if strict { throw .exit(code: 1) }
            return
        }
        let address = kind == "reading" ? census : "\(census)/\(sweep ? "sweeps" : kind == "plan" ? "sweeps/plans" : kind)"
        let content = "application/vnd.census.\(kind)+json"
        let http = HTTP.Client.network(limit: 33_554_432, timeout: .seconds(600))
        let pauses = Self.pauses(waits) ?? []
        var taken = 0
        var missed: [Swift.String] = []
        for file in Self.expanded(files) {
            if sweep && (file.contains("-probe/") || file.contains("-partial/")) {
                print(JSON.object([("file", .string(file)), ("posted", .bool(false)), ("why", .string("a probe or a partial sweep"))]).serialize())
                continue
            }
            let answer: Swift.String
            do throws(Census.Server.Error) {
                let read = try await Census.Server.CLI.Read.bytes(of: file, option: "a file")
                let body = kind == "plan" ? try Self.plan(read, file: file, platform: platform, started: started, run: run) : read
                answer = try await Self.send(body, to: address, content: content, identity: request, secret: secret, http: http, pauses: pauses)
                taken += 1
                print(JSON.object([("file", .string(file)), ("posted", .bool(true)), ("answer", .string(answer))]).serialize())
            } catch {
                missed.append(file)
                Census.Server.CLI.say("::warning::the census did not take \(file): \(error)")
            }
        }
        print(JSON.object([("taken", .number(taken)), ("missed", .number(missed.count))]).serialize())
        guard strict, !missed.isEmpty else { return }
        for file in missed {
            Census.Server.CLI.say(sweep ? Self.again(file) : "::error::the census did not take \(file)")
        }
        throw .exit(code: 1)
    }
}

extension Census.Server.CLI.Post {
    static func plan(
        _ bytes: [Swift.UInt8],
        file: Swift.String,
        platform: Swift.String,
        started: Swift.String,
        run: Swift.String
    ) throws(Census.Server.Error) -> [Swift.UInt8] {
        let plan = try Census.Server.CLI.Record.json(bytes, file: file)
        let parts = (plan["parts"].array ?? []).map { part in
            JSON.object([("id", part["id"]), ("tested", part["tested"])])
        }
        let body = JSON.object([("kind", .string(platform)), ("run", .string(run)), ("started", .string(started)), ("parts", .array(parts))])
        return Swift.Array(body.serialize().utf8)
    }

    static func expanded(_ files: [Swift.String]) -> [Swift.String] {
        files.flatMap { file -> [Swift.String] in
            if file.contains("*") || file.contains("?") { return Self.matched(file) }
            guard file.hasSuffix("/") else { return [file] }
            return Census.Server.CLI.Record.names(in: Swift.String(file.dropLast())).filter { $0.hasSuffix(".json") }.map { file + $0 }
        }
    }

    static func matched(_ pattern: Swift.String) -> [Swift.String] {
        let parts = pattern.split(separator: "/").map(Swift.String.init)
        var paths = [pattern.hasPrefix("/") ? "/" : ""]
        for (index, part) in parts.enumerated() {
            let last = index == parts.indices.last
            paths = paths.flatMap { base -> [Swift.String] in
                guard part.contains("*") || part.contains("?") else { return [base + part + (last ? "" : "/")] }
                return Self.entries(in: base.isEmpty ? "." : base)
                    .filter { $0.folder != last && Self.fits($0.name, part) }
                    .map { base + $0.name + (last ? "" : "/") }
            }
        }
        return paths.sorted { ($0.split(separator: "/").last ?? "", $0) < ($1.split(separator: "/").last ?? "", $1) }
    }

    static func entries(in path: Swift.String) -> [(name: Swift.String, folder: Swift.Bool)] {
        let entries: [File.Directory.Entry]
        do {
            entries = try File.Directory.Contents.list(at: File.Directory(try File.Path(path)))
        } catch {
            return []
        }
        return entries.compactMap { entry -> (name: Swift.String, folder: Swift.Bool)? in
            let name = Swift.String(lossy: entry.name)
            switch entry.type {
            case .file: return (name, false)
            case .directory: return (name, true)

            case .symbolicLink:
                let child = (path.hasSuffix("/") ? path : path + "/") + name
                guard let target = try? File.Path(child) else { return nil }
                if File.System.Stat.isDirectory(at: target) { return (name, true) }
                if File.System.Stat.isFile(at: target) { return (name, false) }
                return nil

            default: return nil
            }
        }
    }

    static func fits(_ name: Swift.String, _ part: Swift.String) -> Swift.Bool {
        let name = Swift.Array(name)
        let part = Swift.Array(part)
        var (n, p) = (0, 0)
        var star: (part: Swift.Int, name: Swift.Int)?
        while n < name.count {
            if p < part.count, part[p] == "?" || part[p] == name[n] {
                n += 1
                p += 1
            } else if p < part.count, part[p] == "*" {
                star = (p, n)
                p += 1
            } else if let back = star {
                star = (back.part, back.name + 1)
                p = back.part + 1
                n = back.name + 1
            } else {
                return false
            }
        }
        while p < part.count, part[p] == "*" { p += 1 }
        return p == part.count
    }

    static func pauses(_ text: Swift.String) -> [Swift.Int]? {
        var pauses: [Swift.Int] = []
        for part in text.split(separator: ",", omittingEmptySubsequences: true) {
            guard let seconds = Swift.Int(Swift.String(part.filter { $0 != " " })), seconds >= 0 else { return nil }
            pauses.append(seconds)
        }
        return pauses
    }

    static func retried(_ code: Swift.Int) -> Swift.Bool {
        code == 401 || code == 429 || code >= 500
    }

    static func again(_ file: Swift.String) -> Swift.String {
        let glob = file.firstRange(of: "/records/").map { Swift.String(file[$0.upperBound...]) } ?? file
        return "::error::the census did not take \(file). Post it again with the workflow sweep-post: gh workflow run sweep-post.yml --repo rule-codes/.github --field records='\(glob)'"
    }

    static func send(
        _ body: [Swift.UInt8],
        to address: Swift.String,
        content: Swift.String,
        identity: GitHub.API.Workflow.Identity.Request?,
        secret: Swift.String?,
        http: HTTP.Client,
        pauses: [Swift.Int]
    ) async throws(Census.Server.Error) -> Swift.String {
        let resource: IETF.RFC.`3986`.URI
        do throws(IETF.RFC.`3986`.Error) {
            resource = try IETF.RFC.`3986`.URI(address)
        } catch {
            throw .configuration("--census \(address) is no address: \(error)")
        }
        guard let audience = resource.base?.value else { throw .configuration("--census \(address) names no host") }
        var headers = IETF.RFC.`9110`.Message.Headers()
        do throws(IETF.RFC.`9110`.Field.Error) {
            headers.append(try .init(name: "Content-Type", value: content))
            if let secret {
                headers.append(try .init(name: Census.Refresh.Hook.signature, value: Census.Refresh.Hook.signature(of: body, secret: secret)))
            }
            headers.append(try .init(name: "User-Agent", value: "census"))
        } catch {
            throw .configuration("a header could not be written: \(error)")
        }
        let message = IETF.RFC.`9110`.Message.Request<[Byte]>(
            method: .post,
            target: .resource(resource),
            headers: headers,
            content: body.map { Byte($0) }
        )
        var failure = "not sent"
        let tries = pauses.count + 1
        for attempt in 1...tries {
            do throws(Census.Server.Error) {
                let response = try await Self.answer(to: message, for: audience, identity: identity, http: http)
                let text = Swift.String(decoding: (response.content ?? []).map(\.underlying), as: Swift.UTF8.self)
                if response.status.isSuccessful { return text }
                failure = "\(response.status.code) \(text.prefix(300))"
                guard Self.retried(Swift.Int(response.status.code)) else {
                    Census.Server.CLI.say("try \(attempt) of \(tries): the census refused it with \(response.status.code); it is not tried again")
                    break
                }
            } catch {
                failure = "\(error)"
            }
            guard attempt < tries else { break }
            let pause = pauses[attempt - 1]
            Census.Server.CLI.say("try \(attempt) of \(tries): not taken (\(failure.prefix(80))); the next try in \(pause) seconds")
            do { try await Swift.ContinuousClock().sleep(for: .seconds(pause)) } catch { break }
        }
        throw .configuration(failure)
    }

    static func request() -> GitHub.API.Workflow.Identity.Request? {
        typealias Request = GitHub.API.Workflow.Identity.Request
        guard let address = Environment.read(Request.address), let bearer = Environment.read(Request.bearer), !address.isEmpty, !bearer.isEmpty else {
            return nil
        }
        return Request(address: address, bearer: bearer)
    }

    /// One try, with a token of its own: GitHub's tokens live for minutes, and the tries last longer.
    static func answer(
        to message: IETF.RFC.`9110`.Message.Request<[Byte]>,
        for audience: Swift.String,
        identity: GitHub.API.Workflow.Identity.Request?,
        http: HTTP.Client
    ) async throws(Census.Server.Error) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
        let client: HTTP.Client
        do throws(GitHub.API.Failure) {
            client = try await identity?.client(for: audience, over: http) ?? http
        } catch {
            throw .configuration("GitHub gave no identity token: \(error)")
        }
        do throws(HTTP.Client.Error) {
            return try await client.send(message)
        } catch {
            throw .configuration("\(error)")
        }
    }
}
