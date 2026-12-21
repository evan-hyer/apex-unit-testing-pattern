# Run one Apex test per case

SfCheck 0.2 adds `SfCases.runOne(rows, caseId, scenario)`. It matches the exact ID, rejects missing or ambiguous matches before verification and uses the same comparison report as `run`. Each native test method supplies isolation. Calling runOne in a loop still shares limits and state.

## Try Relay

Use Node 22 or 24, a Salesforce CLI login and a disposable org. From this checkout, run the following with a fresh org. Omit `-d packages/apex` if you already installed SfCheck 0.2 there.

```sh
npm run cases:generate
npm run cases:check
sf project deploy start -d packages/apex -d examples -o my-dev -w 15
sf apex run test -o my-dev --tests RelayCasesTest.test_four_hours --synchronous --result-format human
sf apex run test -o my-dev --class-names RelayCasesTest --wait 10 --result-format human
```

The first test command runs one method. The second runs all 14 independently. The grouped alternative is `RelayContractTest.allCredits`. The demo includes both for comparison. Pick one for routine CI unless you need both checks.

## Use your own table

1. Copy [the standalone generator](../scripts/sfcheck-generate.cjs) into your project. The unlocked package supplies the Apex API. The generator runs locally with Node and has no npm dependencies.
2. Create a public `@IsTest` class with a `public static void runCase(String caseId)` method. Follow [RelayContractTest](../examples/main/default/classes/RelayContractTest.cls). Load and parse the table, then call `SfCases.runOne(rows, caseId, new MyScenario())`. Keep the resource query outside the budget for the operation under test.
3. Generate a separate class in an existing Salesforce classes directory. Use a new filename. Commit both generated files alongside the table.

```sh
node scripts/sfcheck-generate.cjs cases.resource MyScenario force-app/main/default/classes/MyCasesTest.cls
node scripts/sfcheck-generate.cjs --check cases.resource MyScenario force-app/main/default/classes/MyCasesTest.cls
```

Use the same resource for generation and Apex. The first column must be `case`. Generated IDs support 1–35 ASCII letters or digits with single hyphens or underscores between groups. For example, `four-hours` becomes `test_four_hours`. The generator rejects names that collide under Apex case folding or separator normalization. Leading zeros survive. Use grouped mode for unrestricted labels. Starting in 0.2.1 both class names are checked against [Apex reserved words](https://developer.salesforce.com/docs/platform/apex-dev/references/apex-dev/apex-reserved-words.html).

Only IDs appear in generated methods. Editing an expected amount requires updating the resource alone. Adding, renaming or removing a case requires regeneration. The check command exits unsuccessfully on drift and writes nothing. The generator checks table shape. The scenario's Apex parser checks typed values across the entire table, so a malformed sibling can prevent a focused run.

## Choose the cost deliberately

Relay reads the static resource once per method. One grouped run uses a single read. Running all 14 generated methods uses 14 reads across separate transactions. A focused rerun reads the resource once and calls the policy once. Each generated method gets its own governor limits and rollback. Use [test setup](fixtures.md) for shared database baselines. Measure elapsed time in your org before choosing a suite-wide default.
