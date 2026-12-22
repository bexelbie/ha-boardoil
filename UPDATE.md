# Updating for a new upstream BoardOil release

Maintainer checklist for bumping this wrapper when
[dozigden/boardoil](https://github.com/dozigden/boardoil) cuts a new release.
The daily upstream check opens a version-bump PR after the container smoke tests
pass and adds a changelog entry linking to the upstream release. Review that PR
using this checklist before merging.

## 1. Read the release

- `gh release view vX.Y.Z --repo dozigden/boardoil`
- Note the exact image tag under "Container Images" (e.g. `1.5.1`, no `v`
  prefix) — that's what goes in `Dockerfile`/`config.yaml`, not the git tag.

## 2. Diff the upstream Dockerfile for container-surface changes

```
git -C <path-to-boardoil-checkout> diff v<old>..v<new> -- Dockerfile
```

Look for anything that changes what this wrapper has to expose or translate:

- New/changed `EXPOSE` or `ENV ASPNETCORE_URLS` → port changes in
  `boardoil/config.yaml` (`ports`, `ports_description`, `webui`).
- New required `ENV` vars → may need a new option in `config.yaml`
  (`options`/`schema`) and a translation line in `boardoil/run.sh`.
- Changed health-check path → update `watchdog` in `config.yaml`.
- Changed `/data` layout (db path, images dir, signing key name, backup dir)
  → update `boardoil/DOCS.md`.

If nothing changed here, this is a pure version bump (the common case).

## 3. Diff the upstream LICENSE

```
diff <path-to-boardoil-checkout>/LICENSE boardoil/BOARD_OIL_LICENSE
```

If it differs (copyright year, license type, added notices), copy the new
text over `boardoil/BOARD_OIL_LICENSE` verbatim. This file must stay
byte-identical to whatever upstream ships at the pinned version — it's the
legally required copy of the license for the binary this image redistributes,
not a paraphrase.

## 4. Bump versions (keep these two in lockstep)

- `boardoil/Dockerfile`: `FROM ghcr.io/dozigden/boardoil:X.Y.Z`
- `boardoil/config.yaml`: `version: "X.Y.Z"`

The daily check updates both files. Keep them in sync when editing manually:
the app's displayed version must match the image it runs.

Review the matching entry at the top of `boardoil/CHANGELOG.md`, which Home
Assistant displays as release notes. Summarize relevant upstream changes and
call out migrations, breaking changes, and any required user action; the
automated entry only supplies a version and upstream link.

Run `ruby tests/check_changelog.rb` to check changelog generation and history
preservation after changing the update workflow.

## 5. Confirm the container smoke tests

Check that the PR's **BoardOil container smoke tests** job passes before merging.
It checks clean startup, then creates a board, card, attachment, and profile
image using the base branch's wrapper. It tests the candidate against that
data, checks it again after restarting, and verifies rollback by running the
baseline wrapper on a cold copy made before the upgrade.

To run the same check locally from the candidate checkout with Docker, `curl`,
and `jq`: `bash tests/smoke_upgrade.sh origin/main`. Use the intended base ref
if it is not `origin/main`. The script uses disposable Docker volumes, not
Home Assistant data.

## 6. Merge and confirm the build

Merge to `main` → `.github/workflows/publish.yaml` builds `amd64`, `aarch64`,
and the multi-arch manifest. Confirm all three jobs go green before telling
anyone to update.

## 7. Smoke test on a test Home Assistant instance

Don't consider the bump validated from a green CI run alone:

1. If updating, take a Home Assistant backup that includes BoardOil. Install or
   update the app through Supervisor.
2. Confirm the watchdog (`/api/health`) reports healthy.
3. Restart the app, confirm board data survives (`/data` volume intact).
4. If the release changes authentication or cookies, exercise both the direct-HTTP
   (`allow_insecure_cookies` on) and reverse-proxy (off) paths — `run.sh`
   branches on this option.
