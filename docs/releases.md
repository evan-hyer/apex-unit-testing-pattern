# Release the two libraries independently

## LWC Jest companion

Use a stable semantic version in packages/lwc-jest/package.json. Update the root lockfile, run npm test and the two consumer commands, and merge the change into main. The [workflow](../.github/workflows/publish.yml) tests both supported Salesforce Jest versions. Only the main branch in the owner repository can enter the npm-release environment. A version greater than the registry's latest publishes through npm trusted publishing with provenance. An unchanged version skips publishing. Pull requests only run tests.

The pack job produces one tarball and its SHA-256 digest. Both compatibility jobs and the publish job download that artifact and verify its digest. Only the publish job receives OIDC permission. Registry propagation can lag the successful workflow. Verify the released version with npm view and run the consumer checks with --published. If a bad version ships, publish a corrected higher version. Keep release credentials out of the repo. See [npm trusted publishing](https://docs.npmjs.com/trusted-publishers/).

## Apex source preview

Pin a release tag before deploying packages/apex. Verify in a disposable development org first. Use only one copy of SfCheck and SfCases per org. Salesforce test classes depending on these symbols must be deployed with them or after them.

For future unlocked releases, use a durable project-owned Dev Hub with unlocked packaging enabled. The package directory and scratch definition are prepared. Once ownership is settled, create the package, record its alias and build a validated beta. Verify a separate test consumer and upgrades in clean orgs before promotion. Check the test-only package behavior and coverage requirements. Publish the real 04t ID and installation links only after those steps succeed.

[Salesforce packaging guidance](https://developer.salesforce.com/docs/platform/sfdx-dev/guide/sfdx-dev-unlocked-pkg-create-pkg.html) · [Dev Hub lifecycle](https://developer.salesforce.com/docs/platform/pkg2-dev/guide/sfdx-pkg-enable-devhub.html)
