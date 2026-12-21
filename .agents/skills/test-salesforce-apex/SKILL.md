---
name: test-salesforce-apex
description: Write or review Salesforce Apex tests using the project's testing library, named case tables, isolated fixtures, cache behavior, spies and governor limit checks. Use for Apex services, controllers or triggers.
---

# Test an Apex decision

Read the project's instructions, sfdx-project.json, target code and closest test. Identify the observable decision, units and security context. Verify the library version against package aliases, installed packages or checked-in classes and a working consumer. Use its documented assertions, data providers and scopes where available. Treat proposed APIs in plans as pseudocode. If unavailable, use native System.Assert on supported API versions and explain the fallback. Never silently add an org dependency.

## Choose the test shape

With SfCheck 0.1 or 0.2, use `SfCheck.that(record).hasField(Account.Name, 'Summit')`, `SfCheck.decimalValue(total).because('USD').isEqualTo(90)`, and `SfCheck.strings(events).containsExactly(expected)`. Use `equivalentTo` when order is irrelevant but duplicate counts matter. Use `mask()` before comparing sensitive values. For a table implement `SfCases.Scenario.verify(SfCases.Row row, SfCheck.Report report)`, call `report.compare(row.label + '.field', expected, actual)` for every outcome, and invoke `SfCases.run(rows, scenario)`. The runner checks for empty rows and finalizes the report. Read RelayContractTest in the examples when available.

- For calculations, use named, typed rows with an independent expected result and reason. Include both neighbors of a threshold, an overriding exclusion and invalid input. Verify a resource's header, uniqueness, row count and conversions before executing rows. Query the resource once. Flag conflicting expectations for the same inputs.
- An Apex loop gives one test result. With 0.2 use `SfCases.runOne(rows, caseId, scenario)` from a separate method per ID. If available, run `npm run cases:generate` and `npm run cases:check` for the Relay example. Use separate no-argument @IsTest methods calling the same helper when individual reruns, async work, permissions or DML isolation matter. Collect only known mismatches for pure rows. Fail once with case ID, field, expected and actual. Let unexpected errors retain their stack.
- For exception tests, catch only the expected type and fail if the action returns normally. Verify a stable reason or status where available. Keep the assertion outside a broad catch.
- For bulk work, check record identity, cardinality and duplicates along with changed fields. Compare results by stable key when order is unspecified. Exercise one row and a representative batch, including mixed valid and invalid rows when supported.

## Stage only what the code reads

Build fresh unsaved records for in-memory work. For persisted data, share factory code across classes and stage the common graph in @TestSetup. Insert parents and children in bulk by level. Query a narrow slice by stable key in each method. Test that modifying a staged row in one method leaves the baseline intact in another, in either execution order. Avoid SeeAllData, hard-coded IDs and static handoffs from setup.

Prefer a local map over repeated queries. For a cache, inject a counting source with different values per key. Try East, East, West, East. Assert every returned value and the exact source sequence East, West. Cover zero, misses and invalidation when defined. Use separate instances or users to test isolation. Requery after DML when checking database state.

## Verify cost and behavior

Arrange before Test.startTest(). Take Limits snapshots immediately around the synchronous action inside the same limits context. Check deltas for queries, DML and callouts against the agreed budget. Assert observable async outcomes after Test.stopTest(). Parent counters cannot measure child transactions. Keep timing informational unless a reliable benchmark exists.

For access checks, exercise allowed and denied users and inspect the actual sharing, CRUD and field enforcement mode. Keep customer records and credentials out of diagnostics. Run focused tests and relevant neighbors in the authorized environment. Report the tests actually run, the number of native results versus rows, and any unverified org checks.
