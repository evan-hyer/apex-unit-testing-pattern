# SfCheck | Data-driven testing for Apex and LWC

Test one Salesforce decision from both sides. A single [table of 14 service credits](examples/main/default/staticresources/RelayExamples.resource) drives a real Apex controller test and 14 named Jest cases. The Apex test checks the policy. Jest checks the request and what an agent sees after a mocked response.

| Choose a library | Install | Example |
| --- | --- | --- |
| [SfCheck](packages/apex) | Unlocked package or test-only Apex source | [Compare multiple fields per case](examples/main/default/classes/RelayContractTest.cls) |
| [@evan-hyer/lwc-jest](https://www.npmjs.com/package/@evan-hyer/lwc-jest) | npm dev dependency alongside Salesforce's Jest runner | [Watch a stale response get discarded](examples/main/default/lwc/relayCredit/__tests__/relayCredit.test.js) |

[Summit Supply testing lab](https://github.com/evan-hyer/salesforce-patterns/blob/main/docs/testing.md) · [Fixtures and caching](docs/fixtures.md) · [Research and tradeoffs](docs/design.md) · [Review and validation](docs/review.md) · [Releases](docs/releases.md)

[Run a single case](docs/independent-cases.md) with SfCheck 0.2. The optional generator turns the same 14 rows into 14 native Apex methods. Keep the grouped test when one resource query and a combined report are preferable.

## Install SfCheck for Apex

Choose one installation method per org. Install SfCheck wherever you deploy tests that depend on it.

### Unlocked package

Install [SfCheck 0.2.1](https://github.com/evan-hyer/apex-unit-testing-pattern/releases/tag/sfcheck-v0.2.1) in a [Developer Edition org](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tak0000013V3VAAU) or [sandbox](https://test.salesforce.com/packaging/installPackage.apexp?p0=04tak0000013V3VAAU). With the Salesforce CLI, replace `my-dev` with your authorized org alias.

```sh
sf package install -p 04tak0000013V3VAAU -o my-dev -r -w 10
```

Find newer install IDs in [GitHub Releases](https://github.com/evan-hyer/apex-unit-testing-pattern/releases). The package includes only `SfCheck`, `SfCases` and `SfCheckTest`.

### Source deployment

[![Deploy to Salesforce](https://img.shields.io/badge/Deploy%20to-Salesforce-%2300a1e0?style=for-the-badge&logo=appveyor)](https://githubsfdeploy.herokuapp.com?owner=evan-hyer&repo=apex-unit-testing-pattern&ref=sfcheck-v0.2.1)

The button opens the third-party [GitHub Salesforce Deploy Tool](https://github.com/afawcett/githubsfdeploy) at [SfCheck 0.2.1](https://github.com/evan-hyer/apex-unit-testing-pattern/releases/tag/sfcheck-v0.2.1). Choose a development org or sandbox. Before deploying, check that the preview lists only `SfCheck`, `SfCases` and `SfCheckTest`.

To use the Salesforce CLI directly, [download the source ZIP](https://github.com/evan-hyer/apex-unit-testing-pattern/archive/refs/tags/sfcheck-v0.2.1.zip), extract it and run this command from the extracted directory. Replace `my-dev` with your authorized org alias.

```sh
sf project deploy start -d packages/apex -o my-dev -l RunSpecifiedTests -t SfCheckTest -w 15
```

The source archive also includes the optional Node generator and examples. The command above deploys only the Apex library.

## Apex in five minutes

Clone this repository and set `my-dev` to the alias of an authorized development org. If you installed the package, omit `--source-dir packages/apex` from this check. The dry run leaves no changes behind.

```sh
sf project deploy start --dry-run --target-org my-dev --source-dir packages/apex --source-dir examples --test-level RunSpecifiedTests --tests SfCheckTest --tests RelayContractTest --tests RelayCasesTest --tests RenewalFixtureTest --tests CacheContractTest --wait 15
```

After [installing SfCheck](#install-sfcheck-for-apex), use these checks inside an Apex test.

```java
SfCheck.decimalValue(total).because('partner price in USD').isEqualTo(90);
SfCheck.that(buyer).hasField(Account.Name, 'Summit');
SfCheck.strings(events).containsExactly(new List<String>{'QUOTE_PREVIEWED', 'flush'});
```

Use [the Apex guide](docs/apex.md) for failure grouping, typed rows, exception checks and governor budgets. The library uses API 64.0. The Relay example uses API 67.0.

## Jest in five minutes

In a Salesforce project that already runs sfdx-lwc-jest, install the [companion](packages/lwc-jest/README.md).

```sh
npm install --save-dev @evan-hyer/lwc-jest
```

To run this repo's examples, use Node 22 and the checked-in lockfile. No org credentials are needed.

```sh
npm ci
npm test
npm run consumer -- 7.9.0
npm run consumer -- 8.0.2
```

The consumer command packs the library and installs it into a fresh temporary project. Append `--published` to use the corresponding npm release. The [wire example](examples/main/default/lwc/creditWire/__tests__/creditWire.test.js) covers LDS, Apex configuration, error recovery, accessibility and listener cleanup.

## Break one rule

In a disposable checkout change `minutes >= 240` to `minutes > 240` in [RelayController](examples/main/default/classes/RelayController.cls). Run the dry run again. The grouped method reports three cases together. The generated class reports the same three as separate failures. The first two lines identify the affected decision and amount.

```text
four-hours.reason expected extended, received standard
four-hours.creditCents expected 1250, received 500
```

Restore the threshold and rerun. The mocked UI tests stay green during this mutation because the Apex calculation is outside their scope.

## Agent skills

Copy either complete folder from [.agents/skills](.agents/skills) to your project’s .agents/skills directory. Try `$test-salesforce-apex verify a zero freight rate is cached per zone` or `$test-salesforce-lwc test a double-click while the first quote is pending`.

MIT licensed. This community project draws on [Relay](https://github.com/evan-hyer/salesforce-tests-as-data), [Summit Supply](https://github.com/evan-hyer/salesforce-patterns), [LWC Recipes](https://github.com/trailheadapps/lwc-recipes) and [Nebula Logger](https://github.com/jongpie/NebulaLogger).
