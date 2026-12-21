# Release the two libraries independently

## LWC Jest companion

Use a stable semantic version in packages/lwc-jest/package.json. Update the root lockfile, run npm test and the two consumer commands, and merge the change into main. The [workflow](../.github/workflows/publish.yml) tests both supported Salesforce Jest versions. Only the main branch in the owner repository can enter the npm-release environment. A version greater than the registry's latest publishes through npm trusted publishing with provenance. An unchanged version skips publishing. Pull requests only run tests.

The pack job produces one tarball and its SHA-256 digest. Both compatibility jobs and the publish job download that artifact and verify its digest. Only the publish job receives OIDC permission. Registry propagation can lag the successful workflow. Verify the released version with npm view and run the consumer checks with --published. If a bad version ships, publish a corrected higher version. Keep release credentials out of the repo. See [npm trusted publishing](https://docs.npmjs.com/trusted-publishers/).

## SfCheck unlocked package

For each release, increase the first three numbers of `versionNumber` for `packages/apex` in [sfdx-project.json](../sfdx-project.json). Keep the `.NEXT` suffix so Salesforce assigns the build number. For example, change `0.2.1.NEXT` to `0.2.2.NEXT`. Merge the change into main with the library changes. The [release workflow](../.github/workflows/salesforce-release.yml) also supports manual runs on main.

The main-only GitHub environment `salesforce-release` holds the secret `SF_DEVHUB_AUTH_URL` and the expected org ID in `SF_DEVHUB_ID`. Keep the original Dev Hub and package alias. If access is revoked, reauthorize the same org and replace the environment secret. Never commit an auth URL or paste it into a workflow log.

The workflow requests Salesforce validation and coverage, then installs the beta in a disposable scratch org. After the initial release it installs the previous release first to exercise upgrades. It deploys the examples separately and runs the library and consumer tests, then verifies a single generated method and four deliberate over-budget failures before promotion. A separate job publishes the install ID and links in [GitHub Releases](https://github.com/evan-hyer/apex-unit-testing-pattern/releases).

If a run fails, inspect the failed step before retrying. A retry can reuse a validated beta with the same version and Apex source tree. If promotion succeeded, rerun the same commit to recover missing release notes. A released version is immutable. Ship fixes under a higher version.

[Salesforce packaging guidance](https://developer.salesforce.com/docs/platform/sfdx-dev/guide/sfdx-dev-unlocked-pkg-create-pkg.html) · [Dev Hub lifecycle](https://developer.salesforce.com/docs/platform/pkg2-dev/guide/sfdx-pkg-enable-devhub.html)
