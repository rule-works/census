#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version59 {}
    }

    extension Census_Schema.Version59 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "repositoryRevisions" ("id" INTEGER PRIMARY KEY, "repository" TEXT NOT NULL, "class" TEXT, "concept" TEXT NOT NULL, "head" TEXT NOT NULL, "reader" INTEGER NOT NULL, "dirty" BOOLEAN NOT NULL, "description" TEXT)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "repositoryRevisionsClean" ON "repositoryRevisions" ("repository", "head", "reader") WHERE NOT "dirty""#, as: Void.self),
                #sql(#"CREATE TABLE "runs" ("id" INTEGER PRIMARY KEY, "name" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "runMembers" ("run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE, "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id"), "origin" TEXT, "organization" TEXT NOT NULL, PRIMARY KEY ("run", "revision"))"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "runMembersRevision" ON "runMembers" ("revision", "run")"#, as: Void.self),
                #sql(#"CREATE INDEX "runMembersOrigin" ON "runMembers" ("run", "origin")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "packages" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "isNested" BOOLEAN NOT NULL, "isFixture" BOOLEAN NOT NULL, "tools" TEXT NOT NULL, PRIMARY KEY ("revision", "package"))"#,
                    as: Void.self
                ),
                #sql(
                    #"CREATE TABLE "packageDependencies" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "identity" TEXT NOT NULL, "kind" TEXT NOT NULL, "location" TEXT NOT NULL, "requirement" TEXT NOT NULL, "traits" TEXT NOT NULL, "repository" TEXT, "conditions" TEXT NOT NULL DEFAULT '[]')"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "packageDependenciesKey" ON "packageDependencies" ("revision", "package", "identity")"#, as: Void.self),
                #sql(#"CREATE INDEX "packageDependenciesRepository" ON "packageDependencies" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "products" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL, "library" TEXT, "targets" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "productsKey" ON "products" ("revision", "package", "name")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "packageTraits" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "enables" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "packageTraitsKey" ON "packageTraits" ("revision", "package", "name")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "targetDependencies" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "provider" TEXT, "platforms" TEXT NOT NULL, "traits" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "targetDependenciesPackage" ON "targetDependencies" ("revision", "package", "target")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "imports" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "module" TEXT NOT NULL, "access" TEXT, "isExported" BOOLEAN NOT NULL, "attributes" TEXT NOT NULL, "condition" TEXT NOT NULL, "files" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "importsPackage" ON "imports" ("revision", "package", "target")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "failures" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "reason" TEXT NOT NULL, "isFixture" BOOLEAN NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "failuresPackage" ON "failures" ("revision", "package")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "targets" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL, "path" TEXT, "files" INTEGER NOT NULL, "lines" INTEGER NOT NULL, "concept" TEXT NOT NULL, "exposed" BOOLEAN NOT NULL, "members" INTEGER NOT NULL, "gates" TEXT NOT NULL DEFAULT '[]', "reads" TEXT NOT NULL DEFAULT '[]')"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "targetsKey" ON "targets" ("revision", "package", "name")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "declarations" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "path" TEXT NOT NULL, "kind" TEXT NOT NULL, "cases" INTEGER, "requirements" TEXT NOT NULL, "concept" TEXT NOT NULL, "enclosing" TEXT NOT NULL, "claimed" BOOLEAN NOT NULL, "shape" TEXT NOT NULL DEFAULT '', "isFrozen" BOOLEAN NOT NULL DEFAULT FALSE, "staysUnfrozen" BOOLEAN NOT NULL DEFAULT FALSE, "layout" TEXT NOT NULL DEFAULT '')"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "declarationsTarget" ON "declarations" ("revision", "package", "target")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "checks" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "kind" TEXT NOT NULL, "state" TEXT NOT NULL, "since" TIMESTAMP WITH TIME ZONE NOT NULL, "detail" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "checksKey" ON "checks" ("repository", "head", "kind")"#, as: Void.self),
                #sql(#"CREATE INDEX "checksLatest" ON "checks" ("repository", "kind", "at")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "sweeps" ("id" INTEGER NOT NULL, "kind" TEXT NOT NULL, "run" TEXT NOT NULL, "started" TIMESTAMP WITH TIME ZONE, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "partial" BOOLEAN NOT NULL, "rule" TEXT NOT NULL, "swift" TEXT NOT NULL, "image" TEXT NOT NULL, "results" INTEGER NOT NULL, "green" INTEGER NOT NULL, "red" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "sweepsID" ON "sweeps" ("id")"#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "sweepsRun" ON "sweeps" ("run")"#, as: Void.self),
                #sql(#"CREATE INDEX "sweepsKind" ON "sweeps" ("kind", "at")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "sweepJobs" ("sweep" INTEGER NOT NULL, "name" TEXT NOT NULL, "part" TEXT, "tested" INTEGER, "members" INTEGER, "files" INTEGER, "buildSeconds" INTEGER, "testSeconds" INTEGER, "rounds" INTEGER, "seconds" INTEGER, "queued" TIMESTAMP WITH TIME ZONE, "started" TIMESTAMP WITH TIME ZONE, "completed" TIMESTAMP WITH TIME ZONE, "conclusion" TEXT NOT NULL, "runnerSeconds" INTEGER, "waitSeconds" INTEGER)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "sweepJobsSweep" ON "sweepJobs" ("sweep")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "results" ("sweep" INTEGER NOT NULL, "repository" TEXT NOT NULL, "head" TEXT NOT NULL, "state" TEXT NOT NULL, "reason" TEXT NOT NULL, "detail" TEXT NOT NULL, "tests" INTEGER, "testSeconds" INTEGER, "seconds" INTEGER)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "resultsKey" ON "results" ("repository", "sweep")"#, as: Void.self),
                #sql(#"CREATE INDEX "resultsSweep" ON "results" ("sweep")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "resultDays" ("repository" TEXT NOT NULL, "kind" TEXT NOT NULL, "day" INTEGER NOT NULL, "sweeps" INTEGER NOT NULL, "green" INTEGER NOT NULL, "red" INTEGER NOT NULL, "medianTestSeconds" INTEGER, "longestTestSeconds" INTEGER)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "resultDaysKey" ON "resultDays" ("repository", "kind", "day")"#, as: Void.self),
                #sql(#"CREATE INDEX "resultDaysDay" ON "resultDays" ("kind", "day")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "lint" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "tool" TEXT NOT NULL, "measured" BOOLEAN NOT NULL, "findings" INTEGER NOT NULL, "notes" INTEGER NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "lintKey" ON "lint" ("repository", "head", "tool")"#, as: Void.self),
                #sql(#"CREATE INDEX "lintLatest" ON "lint" ("repository", "tool", "at")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "lintRules" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "tool" TEXT NOT NULL, "rule" TEXT NOT NULL, "severity" TEXT NOT NULL, "findings" INTEGER NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "lintRulesKey" ON "lintRules" ("repository", "tool", "rule", "severity")"#, as: Void.self),
                #sql(#"CREATE INDEX "lintRulesRule" ON "lintRules" ("rule")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "lintTotals" ("sweep" INTEGER NOT NULL, "tool" TEXT NOT NULL, "rule" TEXT NOT NULL, "severity" TEXT NOT NULL, "findings" INTEGER NOT NULL, "repositories" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "lintTotalsSweep" ON "lintTotals" ("sweep")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "harnessResults" ("repository" TEXT NOT NULL, "tool" TEXT NOT NULL, "head" TEXT NOT NULL, "verdict" TEXT NOT NULL, "reason" TEXT NOT NULL, "before" INTEGER NOT NULL, "after" INTEGER NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "harnessResultsKey" ON "harnessResults" ("repository", "tool")"#, as: Void.self),
                #sql(#"CREATE TABLE "signals" ("repository" TEXT NOT NULL, "kind" TEXT NOT NULL, "signal" TEXT NOT NULL, "detail" TEXT NOT NULL)"#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "signalsKey" ON "signals" ("repository", "kind", "signal")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "allocationCounts" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "target" TEXT NOT NULL, "call" TEXT NOT NULL, "count" INTEGER NOT NULL, "expected" INTEGER NOT NULL, "held" BOOLEAN NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "allocationCountsRepository" ON "allocationCounts" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "allocationUncounted" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "target" TEXT NOT NULL, "declaration" TEXT NOT NULL, "reason" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "allocationUncountedRepository" ON "allocationUncounted" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "hopCounts" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "functions" INTEGER NOT NULL, "switches" INTEGER NOT NULL, "spawns" INTEGER NOT NULL, "unknown" INTEGER NOT NULL, "neither" INTEGER NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "hopCountsRepository" ON "hopCounts" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "placements" ("owner" TEXT NOT NULL, "name" TEXT NOT NULL, "visibility" TEXT NOT NULL, "archived" BOOLEAN NOT NULL, "class" TEXT, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "readme" TEXT, "platforms" TEXT, "embeddedTarget" TEXT, "upstream" TEXT, "matches" TEXT, "ci" TEXT, "description" TEXT, "role" TEXT, "latest" TEXT, "organization" TEXT, "tests" INTEGER, "passing" INTEGER, "differences" TEXT, "tagged" TEXT, "exceptions" TEXT, "layer" TEXT, "former" TEXT, "id" INTEGER, "baseline" TEXT, "governs" BOOLEAN, "vendor" TEXT, "clash" TEXT, "names" TEXT)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "placementsKey" ON "placements" ("owner", "name")"#, as: Void.self),
                #sql(#"CREATE TABLE "runDerived" ("run" INTEGER PRIMARY KEY REFERENCES "runs"("id") ON DELETE CASCADE)"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "runCatalogue" ("run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE, "repository" TEXT NOT NULL, "class" TEXT NOT NULL, "depth" INTEGER NOT NULL, "description" TEXT, "platforms" TEXT NOT NULL, "embeddedTarget" TEXT, "products" TEXT NOT NULL, "takes" TEXT NOT NULL, "taken" TEXT NOT NULL, "computed" TEXT, PRIMARY KEY ("run", "repository"))"#,
                    as: Void.self
                ),
                #sql(
                    #"CREATE TABLE "runFindings" ("run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE, "rule" TEXT NOT NULL, "package" TEXT NOT NULL, "detail" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "runFindingsRun" ON "runFindings" ("run")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "verdicts" ("report" TEXT NOT NULL, "key" TEXT NOT NULL, "verdict" TEXT NOT NULL, "job" INTEGER, "reason" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "destination" TEXT, "issue" TEXT, "who" TEXT)"#,
                    as: Void.self
                ),
                #sql(
                    #"CREATE TABLE "interfaces" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "platform" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "interfacesKey" ON "interfaces" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "interfaceSymbols" ("repository" TEXT NOT NULL, "ordinal" INTEGER NOT NULL, "module" TEXT NOT NULL, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "declaration" TEXT NOT NULL, "conformances" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "interfaceSymbolsKey" ON "interfaceSymbols" ("repository", "ordinal")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "coverages" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "platform" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "state" TEXT NOT NULL, "lines" INTEGER NOT NULL, "executedLines" INTEGER NOT NULL, "passed" BOOLEAN NOT NULL, "generated" INTEGER NOT NULL DEFAULT 0)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "coveragesKey" ON "coverages" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "coverageFunctions" ("repository" TEXT NOT NULL, "ordinal" INTEGER NOT NULL, "target" TEXT NOT NULL, "name" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL, "count" INTEGER NOT NULL, "state" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "coverageFunctionsKey" ON "coverageFunctions" ("repository", "ordinal")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "conformances" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "platform" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "state" TEXT NOT NULL, "types" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "conformancesKey" ON "conformances" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "conformanceAnswers" ("repository" TEXT NOT NULL, "ordinal" INTEGER NOT NULL, "target" TEXT NOT NULL, "type" TEXT NOT NULL, "conformance" TEXT NOT NULL, "state" TEXT NOT NULL, "frozen" BOOLEAN NOT NULL, "generic" BOOLEAN NOT NULL, "finding" TEXT NOT NULL, "message" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "conformanceAnswersKey" ON "conformanceAnswers" ("repository", "ordinal")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "unused" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "platform" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "dependents" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "unusedKey" ON "unused" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "unusedSymbols" ("repository" TEXT NOT NULL, "ordinal" INTEGER NOT NULL, "module" TEXT NOT NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL, "word" TEXT NOT NULL, "dependents" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "unusedSymbolsKey" ON "unusedSymbols" ("repository", "ordinal")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "layouts" ("repository" TEXT NOT NULL, "package" TEXT NOT NULL, "path" TEXT NOT NULL, "requirements" TEXT NOT NULL, "layout" TEXT NOT NULL, "isFrozen" BOOLEAN NOT NULL, "head" TEXT NOT NULL, "heads" INTEGER NOT NULL, "since" TIMESTAMP WITH TIME ZONE NOT NULL, PRIMARY KEY ("repository", "package", "path", "requirements"))"#,
                    as: Void.self
                ),
                #sql(#"CREATE TABLE "sweepPlans" ("run" TEXT NOT NULL, "kind" TEXT NOT NULL, "started" TIMESTAMP WITH TIME ZONE NOT NULL, PRIMARY KEY ("run"))"#, as: Void.self),
                #sql(#"CREATE INDEX "sweepPlansStarted" ON "sweepPlans" ("started")"#, as: Void.self),
                #sql(#"CREATE TABLE "sweepPlanParts" ("run" TEXT NOT NULL, "position" INTEGER NOT NULL, "part" TEXT NOT NULL, PRIMARY KEY ("run", "position"))"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "sweepPlanRepositories" ("run" TEXT NOT NULL, "position" INTEGER NOT NULL, "place" INTEGER NOT NULL, "repository" TEXT NOT NULL, PRIMARY KEY ("run", "position", "place"))"#,
                    as: Void.self
                ),
                #sql(
                    #"CREATE TABLE "checkRequests" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "kind" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, PRIMARY KEY ("repository", "head", "kind"))"#,
                    as: Void.self
                ),
                #sql(
                    #"CREATE TABLE "locks" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "owner" TEXT NOT NULL, "name" TEXT NOT NULL, "type" TEXT NOT NULL, "reason" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "locksRevision" ON "locks" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "hiddenCounts" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "functions" INTEGER NOT NULL, "hidden" INTEGER NOT NULL, "unknown" INTEGER NOT NULL, "clean" INTEGER NOT NULL, "taskLocal" INTEGER NOT NULL, "global" INTEGER NOT NULL, "clock" INTEGER NOT NULL, "random" INTEGER NOT NULL, "environment" INTEGER NOT NULL, "files" INTEGER NOT NULL, "network" INTEGER NOT NULL, "processes" INTEGER NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "hiddenCountsRepository" ON "hiddenCounts" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "hiddenEntries" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "function" TEXT NOT NULL, "sources" TEXT NOT NULL, "lines" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "hiddenEntriesRepository" ON "hiddenEntries" ("repository")"#, as: Void.self),
                #sql(#"CREATE TABLE "runUnsettled" ("run" INTEGER PRIMARY KEY REFERENCES "runs"("id") ON DELETE CASCADE)"#, as: Void.self),
                #sql(#"CREATE TABLE "issues" ("issue" TEXT PRIMARY KEY, "state" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "loosenings" ("repository" TEXT NOT NULL, "commit" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL, "kind" TEXT NOT NULL, "test" TEXT NOT NULL, "named" BOOLEAN NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "looseningsKey" ON "loosenings" ("repository", "commit", "file", "line", "kind")"#, as: Void.self),
                #sql(#"CREATE INDEX "looseningsAt" ON "loosenings" ("at")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "generalBodies" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "declaration" TEXT NOT NULL, "highest" TEXT)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "generalBodiesRevision" ON "generalBodies" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "partedTargets" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "parts" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "partedTargetsRevision" ON "partedTargets" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "bodyDigests" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "declaration" TEXT NOT NULL, "digest" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "bodyDigestsRevision" ON "bodyDigests" ("revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "bodyDigestsDigest" ON "bodyDigests" ("digest")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "lintSites" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "tool" TEXT NOT NULL, "rule" TEXT NOT NULL, "severity" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL, "column" INTEGER NOT NULL, "message" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "lintSitesRule" ON "lintSites" ("repository", "tool", "rule")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "placementDepartures" ("owner" TEXT NOT NULL, "name" TEXT NOT NULL, "visibility" TEXT NOT NULL, "archived" BOOLEAN NOT NULL, "description" TEXT, "class" TEXT, "readme" TEXT, "platforms" TEXT, "embeddedTarget" TEXT, "upstream" TEXT, "matches" TEXT, "ci" TEXT, "role" TEXT, "latest" TEXT, "organization" TEXT, "layer" TEXT, "tests" INTEGER, "passing" INTEGER, "differences" TEXT, "tagged" TEXT, "exceptions" TEXT, "former" TEXT, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "gone" TIMESTAMP WITH TIME ZONE NOT NULL, "id" INTEGER, "baseline" TEXT, "governs" BOOLEAN, "vendor" TEXT, "clash" TEXT, "names" TEXT)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "placementDeparturesKey" ON "placementDepartures" ("owner", "name")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "timedMeasures" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "platform" TEXT NOT NULL, "suite" TEXT NOT NULL, "metric" TEXT NOT NULL, "value" BIGINT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "timedMeasuresKey" ON "timedMeasures" ("repository", "head", "platform", "metric", "suite")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "baselineResults" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "kind" TEXT NOT NULL, "state" TEXT NOT NULL, "reason" TEXT NOT NULL, "detail" TEXT NOT NULL, "tests" INTEGER, "testSeconds" INTEGER, "seconds" INTEGER, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "baselineResultsKey" ON "baselineResults" ("repository", "head", "kind")"#, as: Void.self),
                #sql(#"CREATE TABLE "runHeights" ("run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "height" INTEGER NOT NULL)"#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "runHeightsKey" ON "runHeights" ("run", "package")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "runLevels" ("run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE, "repository" TEXT NOT NULL, "rule" TEXT NOT NULL, "findings" INTEGER NOT NULL, "exceptions" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "runLevelsKey" ON "runLevels" ("repository", "run", "rule")"#, as: Void.self),
                #sql(#"CREATE TABLE "ruleZeros" ("repository" TEXT NOT NULL, "rule" TEXT NOT NULL)"#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "ruleZerosKey" ON "ruleZeros" ("repository", "rule")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "bodyPassages" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "declaration" TEXT NOT NULL, "kind" TEXT NOT NULL, "digest" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "bodyPassagesRevision" ON "bodyPassages" ("revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "bodyPassagesDigest" ON "bodyPassages" ("digest")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "mentions" ("revision" INTEGER NOT NULL, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "file" TEXT NOT NULL, "name" TEXT NOT NULL, "lines" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "mentionsName" ON "mentions" ("name", "revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "mentionsRevision" ON "mentions" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "testCounts" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "rule" TEXT NOT NULL, "findings" INTEGER NOT NULL, "platform" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, PRIMARY KEY ("repository", "head", "rule"))"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "testCountsAt" ON "testCounts" ("repository", "at")"#, as: Void.self),
                #sql(#"CREATE TABLE "testBodies" ("repository" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL, "name" TEXT NOT NULL, "digest" TEXT NOT NULL)"#, as: Void.self),
                #sql(#"CREATE INDEX "testBodiesRepository" ON "testBodies" ("repository")"#, as: Void.self),
                #sql(#"CREATE INDEX "testBodiesDigest" ON "testBodies" ("digest", "repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "writtenDeclarations" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "path" TEXT NOT NULL, "kind" TEXT NOT NULL, "access" TEXT NOT NULL, "generics" TEXT NOT NULL, "associated" TEXT NOT NULL, "cases" INTEGER, "stored" INTEGER NOT NULL, "inherits" TEXT NOT NULL, "aliased" TEXT NOT NULL, "isInExtension" BOOLEAN NOT NULL, "isFrozen" BOOLEAN NOT NULL, "staysUnfrozen" BOOLEAN NOT NULL, "requirements" TEXT NOT NULL, "module" TEXT NOT NULL, "condition" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL, "lastLine" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "writtenDeclarationsRevision" ON "writtenDeclarations" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "members" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "owner" TEXT NOT NULL, "isInExtension" BOOLEAN NOT NULL, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "access" TEXT NOT NULL, "isStatic" BOOLEAN NOT NULL, "isMutating" BOOLEAN NOT NULL, "isAsync" BOOLEAN NOT NULL, "thrown" TEXT NOT NULL, "generics" TEXT NOT NULL, "parameters" TEXT NOT NULL, "names" TEXT NOT NULL, "defaults" TEXT NOT NULL, "result" TEXT NOT NULL, "isStored" BOOLEAN NOT NULL, "hasLogic" BOOLEAN NOT NULL, "digest" TEXT NOT NULL, "condition" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL, "lastLine" INTEGER NOT NULL, "isWrittenOut" BOOLEAN NOT NULL DEFAULT FALSE, "isLiteral" BOOLEAN NOT NULL DEFAULT FALSE)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "membersRevision" ON "members" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "extensions" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "extended" TEXT NOT NULL, "module" TEXT NOT NULL, "conformances" TEXT NOT NULL, "requirements" TEXT NOT NULL, "surface" INTEGER NOT NULL, "nested" INTEGER NOT NULL, "condition" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL, "lastLine" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "extensionsRevision" ON "extensions" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "memberUses" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "name" TEXT NOT NULL, "count" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "memberUsesRevision" ON "memberUses" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "memberCalls" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "from" TEXT NOT NULL, "member" TEXT NOT NULL, "name" TEXT NOT NULL, "file" TEXT NOT NULL, "count" INTEGER NOT NULL, "type" TEXT NOT NULL DEFAULT '')"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "memberCallsRevision" ON "memberCalls" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "typeReferences" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "from" TEXT NOT NULL, "member" TEXT NOT NULL, "module" TEXT NOT NULL, "chain" TEXT NOT NULL, "position" TEXT NOT NULL, "isGeneric" BOOLEAN NOT NULL, "count" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "typeReferencesRevision" ON "typeReferences" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "resolvedReferences" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "from" TEXT NOT NULL, "member" TEXT NOT NULL, "position" TEXT NOT NULL, "type" TEXT NOT NULL, "declaringPackage" TEXT NOT NULL, "declaringTarget" TEXT NOT NULL, "isAmbiguous" BOOLEAN NOT NULL, "count" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "resolvedReferencesRevision" ON "resolvedReferences" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "allocationGrowth" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "target" TEXT NOT NULL, "call" TEXT NOT NULL, "reason" TEXT NOT NULL, "size" BIGINT NOT NULL, "calls" BIGINT NOT NULL, "bytes" BIGINT NOT NULL, "doubledCalls" BIGINT NOT NULL, "twiceBytes" BIGINT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "allocationGrowthRepository" ON "allocationGrowth" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "targetLines" ("repository" TEXT NOT NULL, "head" TEXT NOT NULL, "target" TEXT NOT NULL, "lines" INTEGER NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, PRIMARY KEY ("repository", "head", "target"))"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "targetLinesAt" ON "targetLines" ("repository", "at")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "interfaceShifts" ("repository" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL, "module" TEXT NOT NULL, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "declaration" TEXT NOT NULL, "count" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "interfaceShiftsAt" ON "interfaceShifts" ("repository", "at")"#, as: Void.self),
            ]
        }
    }
#endif
