# Stage data once and test cache behavior

## Prefer the cheapest fixture that exercises the decision

- Pure calculation or input validation — construct values or unsaved sObjects. Relay checks 14 rows with one resource query and no database writes.
- Related records required — [RenewalFixtureTest](../examples/main/default/classes/RenewalFixtureTest.cls) stages one Account and two Contacts in @TestSetup. Each test reads its own slice. One deletes a Contact and re-queries. The other still sees both records. Use a stable synthetic key and keep org-specific fields in the consumer factory.
- Multiple classes — reuse builder code and bulk insert by dependency level. Share mutable records only within a single test that deliberately exercises transitions. See [Salesforce test setup](https://developer.salesforce.com/docs/platform/apex-dev/references/apex-dev/apex-testing-testsetup-using.html).
- Jest — call jsonFixture once per template, then call the returned factory for each row. Create fresh DOM, mock responses, listeners and promises. Explicitly reset mock implementations.

## What the Trailhead measurement showed

A disposable validation compared four methods that each created a parent and two children with four methods reading the same shape staged in @TestSetup. Both paths queried the parent and its children and checked the count. The probe recorded Limits deltas through intentional assertion messages after each check. The probe is excluded from the distributed tests.

| Metric | Rebuild each time | Shared setup |
| --- | ---: | ---: |
| Explicit insert statements across four methods including setup | 8 | 2 |
| DML statements per measured method | 2 | 0 |
| Top-level SOQL per measured method | 1 | 1 |
| CPU in ms across four observations | 20, 13, 15, 15 | 9, 7, 6, 6 |
| Heap delta in bytes at observation | 246 | 245 |

The parent query includes a child relationship subquery. The example budgets these separately with getQueries and getAggregateQueries. CPU and heap observations exclude the one-time setup phase. Heap delta is not peak memory. Treat this as one small org-specific sample. The reliable savings here are six explicit insert statements. Measure total suite time in your own org with its automation before predicting latency.

## Cache the right thing

[CacheContractTest](../examples/main/default/classes/CacheContractTest.cls) exercises a cold miss, a cached zero, distinct keys, exact expiry, invalidation, a failed lookup followed by a retry, and isolation between instances. It passes time explicitly and requires no Platform Cache allocation.

For queries, prefer one bulk read and a map keyed by the inputs that control access and results. Do not use a static field to pass setup IDs into another method. Refresh after writes, keep user-specific results separate and test access changes. Test database state by requerying. A cache cannot prove a write succeeded.

For application-level Platform Cache, inject a fake for deterministic unit tests. Check the actual provisioned partition separately. An evicted entry must be recoverable.
