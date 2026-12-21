# Write an Apex test

Use `SfCheck.that(value)` for exact checks, `isNull()`, `isNotNull()` and `hasField(Account.Name, expected)`. Select every field you check. An unqueried field should fail loudly. Use `mask().isEqualTo(expected)` for sensitive values and a generic label. Do not pass private values to a report or a reason.

`decimalValue(actual).isWithin(tolerance, expected)` accepts both edges. Use exact amounts for integer cents. `strings(actual).containsExactly(expected)` checks order and `equivalentTo` compares frequencies including duplicates.

## Check a table

Implement SfCases.Scenario and pass an instance to SfCases.run. The [Relay example](../examples/main/default/classes/RelayContractTest.cls) queries the static resource once, then validates the entire file before invoking the controller. Each verify method must call report.compare at least once. Include the case ID and field in the path. The runner reports up to ten differences and the omitted count. Unexpected exceptions stop execution.

The first header cell must be case. Use unique IDs, unquoted cells, no blank values or padding, lowercase true and false, and canonical signed 32-bit integer values. Use the same header and conversion lists in Jest. The expected results come from the policy. Never regenerate them from the method being tested.

For inline data, pass a List<SfCases.Row> with each row constructed from a Map<String,String> containing a case key. Validate custom inline input in the consumer. For a single grouped comparison, implement SfCheck.Checks and call SfCheck.together. See [SfCheckTest](../packages/apex/main/default/classes/SfCheckTest.cls).

## Run a single case

With SfCheck 0.2, call `SfCases.runOne(rows, caseId, scenario)` from a native test method. Follow [the generator guide](independent-cases.md) to create and check those methods from the table.

## Keep Salesforce execution explicit

All rows in one method share limits and produce one Salesforce result. If rows need independent rollback, users or reruns, write separate no-argument @IsTest methods that call a shared helper. A new method gets its own transaction. Keep startTest, stopTest and runAs visible.

Implement SfCheck.Action and call SfCheck.throwsType(ExpectedException.class, action) to check the exact type and inspect the returned exception. Native assertion failures remain fatal. Never suppress unexpected exceptions.

Take a new SfCheck.Budget immediately before the synchronous action, within the same limits context. Call atMost(maxQueries, maxDmlStatements, maxCallouts) afterward. The first argument counts top-level SOQL. Chain atMostChildQueries(maxQueries) for child relationship subqueries. A budget cannot observe child transactions. Check their durable effects after stopTest.
