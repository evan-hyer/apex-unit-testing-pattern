#!/usr/bin/env bash
set -euo pipefail

package=$(jq -er '.packageAliases.SfCheck' sfdx-project.json)
number=$(jq -er '.packageDirectories[] | select(.package == "SfCheck" and .path == "packages/apex") | .versionNumber' sfdx-project.json)
[[ "$package" == 0Hoak0000008J3tCAE && "$number" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.NEXT$ ]]
version=${number%.NEXT}
source=$(git rev-parse HEAD:packages/apex)
echo "version=$version" >> "$GITHUB_OUTPUT"

sf package version list -p "$package" -v packaging --verbose --json > versions.json
latest=$(jq -r '[.result[] | select(.IsReleased)] | max_by([.MajorVersion,.MinorVersion,.PatchVersion,.BuildNumber]) | .Version // empty' versions.json)
if [[ -n "$latest" ]]; then
  if [[ "${latest%.*}" == "$version" ]]; then
    echo "SfCheck $latest is already released."
    jq -er --arg v "$latest" '.result[] | select(.Version == $v) | "install=" + .SubscriberPackageVersionId' versions.json >> "$GITHUB_OUTPUT"
    exit 0
  fi
  if ! printf '%s\n' "${latest%.*}" "$version" | sort -V -C; then
    echo "Choose a version higher than $latest." >&2
    exit 1
  fi
  jq -er --arg v "$latest" '.result[] | select(.Version == $v) | "previous=" + .SubscriberPackageVersionId' versions.json >> "$GITHUB_OUTPUT"
fi

# A retry can reuse a validated beta built from the same package source.
install=$(jq -r --arg v "$version." --arg source "$source" '
  [.result[] | select((.Version | startswith($v)) and .Tag == $source
    and .IsReleased == false and .ValidationSkipped == false and .HasPassedCodeCoverageCheck == true)]
  | max_by(.BuildNumber) | .SubscriberPackageVersionId // empty' versions.json)
if [[ -z "$install" ]]; then
  sf package version create -p "$package" -v packaging --installation-key-bypass \
    --code-coverage --tag "$source" --wait 30 --json > build.json || {
      jq '.message, .result.Error' build.json >&2
      exit 1
    }
  install=$(jq -er '.result | select(.Status == "Success" and .HasPassedCodeCoverageCheck == true) | .SubscriberPackageVersionId' build.json)
fi
[[ "$install" =~ ^04t[A-Za-z0-9]{15}$ ]]
echo "Testing SfCheck $version ($install)"
echo "install=$install" >> "$GITHUB_OUTPUT"
echo "test=true" >> "$GITHUB_OUTPUT"
