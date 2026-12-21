# Review and validation

Two independent code reviews covered the Apex helpers, the Jest companion, their consumers and the release workflow. The checks below distinguish observed behavior from deployment assumptions.

## Defects reproduced

| Defect | Regression check |
| --- | --- |
| An absent action could satisfy an expected NullPointerException | Reject missing arguments before invoking the action. Rethrow an unexpected exception unchanged. |
| Wire matching accepted an extra undefined parameter | Require strict key comparison. [Salesforce wire configuration](https://developer.salesforce.com/docs/platform/lwc/guide/data-wire-service-about.html) gives undefined a specific meaning. |
| Polling failed as soon as a DOM query returned null | Retry a synchronous TypeError through the bounded microtask window. Reject async assertion callbacks separately. |
| Submitting a second request hid a broken input reset | Remove the version increment in a disposable copy. Both late resolve and late reject tests fail after an edit without resubmission. |
| Observing the first event missed a delayed duplicate | Queue a second success event in a disposable copy. The [Summit test](https://github.com/evan-hyer/salesforce-patterns/blob/main/testing/jest/summitChecks.test.js) now reports two events after rendering. |
| A second packaging step could ship different code | [GitHub Actions](https://github.com/evan-hyer/apex-unit-testing-pattern/actions/runs/50677423412) packs once. Both runners and the publish job verify the same digest. |

## Evidence

- Node 22, npm package 0.1.2, Salesforce Jest 7.9.0 and 8.0.2. Each fresh install passed six Node checks and 21 Jest cases. The two runs exercise the same suite. Summit separately passed 28 baseline and seven companion cases.
- Salesforce CLI check-only deployments in a Trailhead Playground exercised the Apex checks, Relay policy, related-record setup and cache example. A combined validation included the Summit pattern tests, optional SfCheck consumer and Nebula Logger adapter. No user data or org credentials are part of the examples.
- An intentional change to the Relay four-hour rule produced six field mismatches across three cases. A batch of 200 mismatches verifies the ten-message bound and zero additional queries, child queries, DML or callouts.
- The declaration file was checked with TypeScript 5.9 in strict mode using both global Jest types and imported expect. A typed CustomEvent exposes its detail.

## Remaining static analysis findings

Salesforce Code Analyzer's recommended PMD and ESLint rules reported 15 moderate and 74 low findings on the reviewed library and example paths, including the optional Summit suite. No high or critical findings were reported. ESLint did not load the standalone declaration file into a TypeScript project, so the separate TypeScript check matters.

Four moderate findings concern Node imports and wire adapters in Jest-only code. Seven concern tests using custom assertions. The other four concern CSV parser complexity, parameter count and the Boolean input in Relay's public example. The low findings concern ApexDoc and runAs suggestions. No blanket rule suppressions were added. Narrow parsing assumptions and the absence of a permissions matrix are real limits. Add user-context tests when extending these examples to protected data.

The first unlocked package passed a clean scratch-org install. All 12 Apex tests passed with the examples deployed separately. A Trailhead check-only deployment of the source passed the same 12 tests.

[SfCheck 0.2 validation](https://github.com/evan-hyer/apex-unit-testing-pattern/actions/runs/50833697436) upgraded 0.1.2 in a scratch org, ran 28 Apex tests and reran only `RelayCasesTest.test_four_hours`. A Trailhead check-only deployment passed all 28. Changing `>= 240` to `> 240` in a disposable copy failed exactly three of 14 generated tests (`test_four_hours`, `test_exact_cap`, `test_above_cap`). The grouped example exercises the same cases again.

## 0.2.1 review follow-up

The [review fixes](https://github.com/evan-hyer/apex-unit-testing-pattern/pull/2) address five findings. A Trailhead check-only deployment passed all 28 tests. Additional checks used disposable copies of the source.

| Finding | Regression evidence |
| --- | --- |
| Fixed case count | A fifteenth row at minute 241 passed alongside the other 14 and the grouped test. The release compares the actual method names with the table. |
| Unrelated handled errors | Replacing the validation message caused all four invalid-input cases and the grouped test to fail. |
| Repeated reports | Two calls to finish on a 200-mismatch report must produce identical diagnostics with 190 omissions. |
| Reserved identifiers | Generator tests cover both class arguments, mixed case and allowed contextual keywords. |
| Over-budget behavior | Each of four check-only probes must fail for exactly one excess operation. The release checks the test names and assertion messages for SOQL, child queries, DML and mocked callouts. |

The [release workflow](https://github.com/evan-hyer/apex-unit-testing-pattern/actions/runs/50839603053) keeps these intentional failures outside the package. A compilation error or unrelated test failure fails the workflow. Review expected values separately when a policy changes. Matching method names alone cannot verify business intent.

The checks do not demonstrate a production deployment, browser end-to-end behavior or a production Platform Cache partition. See [fixture costs](fixtures.md) and [release procedure](releases.md).
