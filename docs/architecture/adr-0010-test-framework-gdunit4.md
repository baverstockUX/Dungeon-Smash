# ADR-0010: Test Framework (gdUnit4) and CI

## Status
Accepted (by Christian, 2026-12-05)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
Logic stories need automated tests that run headless in CI. We vendor gdUnit4 6.2.2 in `addons/gdUnit4`, keep suites in `tests/unit/` and `tests/integration/`, and run the `CLAUDE.md` headless command in a GitHub Actions job pinned to Godot 4.7.2.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM (4.7.2 not yet listed by gdUnit4) |
| **References Consulted** | `current-best-practices.md` (Command Line section), `VERSION.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Local editor version matches CI (installed version is NOT DETERMINED) |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 |
| **Enables** | Story Done gates for Logic and Integration stories |
| **Blocks** | None |
| **Ordering Note** | Land before the first system so tests are written first |

## Context
The reference says gdUnit4 6.2.x lists Godot 4.5 to 4.7.1 as compatible, and 6.2.2 was observed running on 4.7.2 with stable exit codes.

## Decision
- Pin gdUnit4 6.2.2, committed under `addons/gdUnit4`; upgrades go through technical-director.
- Suites: `tests/unit/<system>/test_<subject>.gd` and `tests/integration/<system>/`, extending `GdUnitTestSuite`; fixtures in `tests/fixtures/`; naming per `.claude/rules/test-standards.md`. Unit tests use fixed seeds and the in-memory `FileStore`.
- Exit codes: 0 pass; 100 failures; 101 warnings, including orphan nodes, treated as failure; 105 parse error; 1 before import. "No test cases found" exits 0, so CI fails on that text.
- A fresh checkout imports first, retried once because the 4.7 first import was seen to segfault (139) in 3 of 17 runs.

```yaml
name: tests
on: [push, pull_request]
jobs:
  gdunit:
    runs-on: ubuntu-24.04
    env: { GODOT: "4.7.2" }
    steps:
      - uses: actions/checkout@v4
      - run: |
          curl -fsSLo g.zip "https://github.com/godotengine/godot/releases/download/${GODOT}-stable/Godot_v${GODOT}-stable_linux.x86_64.zip"
          unzip -q g.zip && mv "Godot_v${GODOT}-stable_linux.x86_64" godot
      - run: ./godot --headless --path . --import || ./godot --headless --path . --import
      - run: |
          set -o pipefail
          ./godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode | tee test.log
          ! grep -q "No test cases found" test.log
      - run: "! grep -rnE '\\b(randi|randf|randomize)\\(' src/"
```

## Alternatives Considered
- **GUT**: mature, simpler; gdUnit4 is already wired into the studio's skills and CLAUDE.md. Rejected.
- **Custom runner**: no dependency, no assertions library or reports. Rejected.

## Consequences
- Positive: one command locally and in CI; reports in `res://reports/`.
- Negative: CI downloads Godot each run (cache later); orphan warnings fail builds.

## Risks
- gdUnit4 6.2.2 on 4.7.2 is observed, not listed. Mitigation: watch gdUnit4 releases and bump on listing.
- Two expected `ERROR:` lines about the remote port look like failures. Mitigation: documented here; ignore them.

## GDD Requirements Addressed
Foundational. Enables the Testing Standards in `.claude/docs/coding-standards.md`.

## Validation Criteria
A deliberately failing test fails the job with exit 100; a parse error fails with 105.

## Engine Verification Notes

- Confirmed on Linux, 2026-12-05 (foundation layer): gdUnit4 6.2.2 (`plugin.cfg` version 6.2.2, taken from the `v6.2.2` git tag's `addons/gdUnit4` with its own `test/` folder removed, because the release zip URL was not reachable from the build session) runs on Godot 4.7.2 stable with the command above: exit 0 with every suite passing, exit 100 with a failing assertion. No version change was needed. Suite files follow `.claude/rules/test-standards.md` (`<subject>_test.gd`), which supersedes the `test_<subject>.gd` form in the Decision above.
- Confirmed in `current-best-practices.md`: the CI command, flags, gdUnit4 compatibility (6.2.x lists 4.5 to 4.7.1; 6.2.2 runs on 4.7.2), exit codes, orphan behaviour, import crash rate and the need to import first.
- Unverified: the exact Linux release asset name in the download URL; the default Ubuntu runner's OpenGL libraries are not needed headless (expected, untested).
