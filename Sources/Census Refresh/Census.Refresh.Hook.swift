#if Refresh
    public import Cardinal
    public import Census
    public import GitHub_API
    public import IETF_RFC_9110

    extension Census.Refresh {
        public enum Hook {}
    }

    extension Census.Refresh.Hook {
        public static let signature = GitHub.API.Webhook.Signature.field.description
        public static let event = GitHub.API.Webhook.Event.field.description

        public static func verifies(_ signature: Swift.String, body: [Swift.UInt8], secret: Swift.String) -> Swift.Bool {
            GitHub.API.Webhook.Signature.verifies(signature, body: body, secret: secret)
        }

        public static func signature(of body: [Swift.UInt8], secret: Swift.String) -> Swift.String {
            GitHub.API.Webhook.Signature(of: body, secret: secret).text
        }

        public static func pushed(_ body: [Swift.UInt8]) -> GitHub.API.Repository.Slug? {
            guard let push = GitHub.API.Webhook.Push(body), push.isDefault else { return nil }
            return push.repository
        }
    }

    extension Census.Refresh.Hook {
        public static let readings = Route.readings.target

        public static let reading = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.reading+json"))

        public static let sweeps = Route.sweeps.target

        public static let sweep = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.sweep+json"))

        public static let plans = Route.plans.target

        public static let plan = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.plan+json"))

        public static let harnesses = Route.harnesses.target

        public static let harness = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.harness+json"))

        public static let placements = Route.placements.target

        public static let placement = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.placement+json"))

        public static let interfaces = Route.interfaces.target

        public static let interface = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.interface+json"))

        public static let coverages = Route.coverages.target

        public static let coverage = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.coverage+json"))

        public static let conformances = Route.conformances.target

        public static let conformance = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.conformances+json"))

        public static let unused = Route.unused.target

        public static let usage = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.unused+json"))

        public static let tests = Route.tests.target

        public static let testing = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.tests+json"))

        public static let growth = Route.growth.target

        public static let growing = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.growth+json"))

        public static let requests = Route.requests.target

        public static let requested = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.requests+json"))

        public static let speeds = Route.speeds.target

        public static let speed = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.speed+json"))

        public static let replays = Route.replays.target

        public static let replay = IETF.RFC.`9110`.MediaType(type: .application, subtype: .init(__unchecked: (), rawValue: "vnd.census.replay+json"))

        public static func limit(_ type: IETF.RFC.`9110`.MediaType?) -> Cardinal? {
            if type?.type == reading.type && type?.subtype == reading.subtype { return Cardinal(64 << 20 as UInt) }
            if type?.type == sweep.type && type?.subtype == sweep.subtype { return Cardinal(32 << 20 as UInt) }
            if type?.type == interface.type && type?.subtype == interface.subtype { return Cardinal(32 << 20 as UInt) }
            if type?.type == coverage.type && type?.subtype == coverage.subtype { return Cardinal(32 << 20 as UInt) }
            if type?.type == conformance.type && type?.subtype == conformance.subtype { return Cardinal(32 << 20 as UInt) }
            if type?.type == usage.type && type?.subtype == usage.subtype { return Cardinal(32 << 20 as UInt) }
            if type?.type == testing.type && type?.subtype == testing.subtype { return Cardinal(32 << 20 as UInt) }
            if type?.type == growing.type && type?.subtype == growing.subtype { return Cardinal(8 << 20 as UInt) }
            if type?.type == requested.type && type?.subtype == requested.subtype { return Cardinal(8 << 20 as UInt) }
            if type?.type == speed.type && type?.subtype == speed.subtype { return Cardinal(8 << 20 as UInt) }
            if type?.type == replay.type && type?.subtype == replay.subtype { return Cardinal(1 << 20 as UInt) }
            if type?.type == plan.type && type?.subtype == plan.subtype { return Cardinal(8 << 20 as UInt) }
            if type?.type == harness.type && type?.subtype == harness.subtype { return Cardinal(8 << 20 as UInt) }
            if type?.type == placement.type && type?.subtype == placement.subtype { return Cardinal(8 << 20 as UInt) }
            return nil
        }

        public static func serves(_ target: IETF.RFC.`9110`.Target) -> Swift.Bool {
            Route(target: target) != nil
        }
    }
#endif
