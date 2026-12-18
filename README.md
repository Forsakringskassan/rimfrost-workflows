# rimfrost-workflows

Shared reusable GitHub Actions workflows for Rimfrost service repos.

## Available workflows

### `check-internal-deps`

Checks that all `se.fk.rimfrost.*` dependencies in `pom.xml` are up to date against GitHub Packages.

Renovate handles third-party dependency updates automatically but deliberately excludes `se.fk.*` packages (see `Forsakringskassan/renovate-config`). This workflow fills that gap.

**What it does:**
- Runs the Maven Versions Plugin scoped to `se.fk.rimfrost.*` on every PR
- Emits a highlighted warning annotation in the job log for each outdated dependency
- Writes a summary table to the PR Checks tab
- Fails the check (exit 1) if any outdated dependencies are found

**Usage — add to your repo's `.github/workflows/check-internal-deps.yaml`:**

```yaml
name: Check internal dependency updates

on:
  pull_request:

jobs:
  check-internal-deps:
    uses: Forsakringskassan/rimfrost-workflows/.github/workflows/check-internal-deps.yaml@main
    permissions:
      contents: read
      packages: read
```

**Intentional version pins:**

If a PR deliberately stays on an older version of an internal dependency (e.g. due to a breaking API change pending a migration), add a `.mvn/versions-rules.xml` to your repo:

```xml
<rules>
  <rule groupId="se.fk.rimfrost.team" artifactId="rimfrost-service-team-openapi-jaxrs-spec">
    <ignoreVersions>
      <ignoreVersion>2.0.0</ignoreVersion> <!-- breaking API, tracked in FKPOC-XXXX -->
    </ignoreVersions>
  </rule>
</rules>
```
