# What to borrow from .NET testing

| Inspiration | Salesforce application |
| --- | --- |
| [xUnit typed theory data](https://xunit.net/xunit.analyzers/rules/xUnit1042) and [NUnit case sources](https://docs.nunit.org/articles/nunit/writing-tests/attributes/testcasesource.html) | Validate typed columns before any action. Run the same committed expectations through Apex and Jest. |
| [NUnit multiple assertions](https://docs.nunit.org/articles/nunit/writing-tests/assertions/multiple-asserts.html) | Collect related field differences and preserve the failing row name. |
| [NUnit collection equivalence](https://docs.nunit.org/articles/nunit/writing-tests/constraints/CollectionEquivalentConstraint.html) | Preserve duplicates. A set would hide an extra event. |
| [xUnit shared fixtures](https://xunit.net/docs/shared-context.html) | Use class-level Salesforce setup and fresh Jest instances. |
| [NUnit pairwise](https://docs.nunit.org/articles/nunit/writing-tests/attributes/pairwise.html) | For larger matrices, cover pairs of values while retaining handwritten boundary cases. Pairwise coverage cannot guarantee three-way interactions. |
| [xUnit row traits](https://api.xunit.net/v3/3.1.0/Xunit.ITheoryDataRow.html) | Future tooling could group named cases by feature, access context and cost. Use native Salesforce test suites at class granularity today. |
| [xUnit duplicate-data checks](https://xunit.net/xunit.analyzers/rules/xUnit1025) | Reject duplicate case IDs now. A later linter could catch contradictory outcomes under different IDs. |
| [NUnit time budgets](https://docs.nunit.org/articles/nunit/writing-tests/attributes/maxtime.html) | Give deterministic Salesforce operation counts priority over timing thresholds. |

## Existing Apex libraries

[FluentAssert](https://github.com/SalesforceLabs/FluentAssert) and [Apex Mock](https://github.com/berehovskyi/apex-mock) already demonstrate fluent expectations. [Apex Mockery](https://github.com/salesforce/apex-mockery) and [fflib ApexMocks](https://github.com/apex-enterprise-patterns/fflib-apex-mocks) cover interaction testing. [TestDataFactory](https://github.com/benahm/TestDataFactory) and [Apex Test Kit](https://github.com/apexfarm/ApexTestKit) cover data creation. [Apex Performance Testing](https://github.com/processity/apex-performance-testing) focuses on performance measurement.

The focus here is one named business table, two platform-specific checks and useful diagnostics. Keep specialized mocking and data-generation tools where they already work. No claim of novelty is needed.

## Limits

The Jest suite uses stubs for base components and Apex. It cannot prove browser or database behavior. An Apex table gives one native result. The [optional generator](independent-cases.md) creates separate methods for independent reruns. Matrix generation, automatic retries and a general-purpose mocking engine remain outside the library.
