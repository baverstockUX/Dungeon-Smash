# Build, Test and Deploy

How to run the tests, export the game and publish it. Decisions behind this
page: ADR-0001 (Compatibility renderer, threadless Web export), ADR-0003 (JSON
data shipped as non-resource files) and ADR-0010 (gdUnit4 and CI).

Every command below runs from the repository root. `$G` is the Godot 4.7.2
stable Linux editor binary (`Godot_v4.7.2-stable_linux.x86_64`, from the
official GitHub release).

## 1. Import

A fresh checkout, and any change that adds or renames a `class_name` script,
needs an import before anything else runs:

```sh
$G --headless --path . --import
```

The 4.7 first import occasionally segfaults (exit 139). Run it again; CI
retries once automatically.

## 2. Tests

The whole suite (unit and integration, gdUnit4 6.2.2 vendored in
`addons/gdUnit4`):

```sh
$G --headless -s -d --path . res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode
```

One system: replace `res://tests` with `res://tests/unit/<system>` (repeat
`-a` for several folders).

| Exit code | Meaning |
|---|---|
| 0 | every test passed |
| 100 | at least one failure |
| 101 | warnings, including orphan nodes (treated as a failure) |
| 105 | a parse error in a suite |
| 1 | the project was not imported |

"No test cases found" also exits 0; CI fails on that text. Reports land in
`reports/` (not shipped). Two `ERROR:` lines about the remote debug port are
expected with `--remote-debug` and can be ignored.

### The data gate

`tests/integration/data/game_data_valid_test.gd` loads the real `res://data`
and fails on any data error or warning, on a missing balance section (the
`SECTIONS` list) or on a missing gameplay action in `controls.json`. A quick
check without the suite is a headless boot:

```sh
$G --headless --path . --quit-after 120
```

It should print `Boot: data errors=0, ...` and no `DATA ERROR` or
`DATA WARNING` line.

## 3. Continuous integration

`.github/workflows/tests.yml` runs on every push to `main`, on every pull
request and on demand. It:

1. downloads Godot 4.7.2 for Linux from the official release (cached by
   version, so later runs skip the download);
2. imports the project (retried once);
3. runs the suite with the command above and fails on a non-zero exit or on
   "No test cases found";
4. fails if `src/` calls a global random function (`randi()`, `randf()`,
   `randomize()` and friends) instead of an injected `RandomNumberGenerator`
   (ADR-0004);
5. uploads `reports/` and the log as the `gdunit-report` artifact.

To bump Godot, change `GODOT_VERSION` in both workflows and in this page.

## 4. Web export

The export preset lives in `export_presets.cfg` at the repository root:

| Setting | Value | Why |
|---|---|---|
| Preset name | `Web` | used by the command line and CI |
| Thread support | off | GitHub Pages cannot send COOP/COEP headers (ADR-0001) |
| Renderer | Compatibility (from `project.godot`) | WebGL 2 |
| Include filter | `data/*.json, assets/art/sprites/*/sprite.json` | read with `FileAccess` at run time, so they must ship whatever the editor classifies them as (ADR-0003, ADR-0009) |
| Exclude filter | `prototypes/*, tests/*, addons/gdUnit4/*, production/*, design/*, docs/*, reports/*, tools/*, studio-tests/*, tmp/*, assets/art/_wip/*` | keeps tooling, tests and documents out of the pack |

Templates: install the 4.7.2 `web_nothreads_release.zip` and
`web_nothreads_debug.zip` (from `Godot_v4.7.2-stable_export_templates.tpz`)
into `~/.local/share/godot/export_templates/4.7.2.stable/`. Then:

```sh
$G --headless --path . --export-release "Web" /tmp/web-build/index.html
cd /tmp/web-build && python3 -m http.server 8765
# open http://127.0.0.1:8765/index.html
```

The browser must load the page over HTTP; opening `index.html` as a file does
not work. Any new file the game reads with `FileAccess` (rather than `load()`)
must be added to the include filter, or it will exist in the editor and be
missing on the web.

Measured on 2026-12-05: `index.pck` 1.9 MB (1.4 MB gzipped), `index.wasm`
38 MB (10 MB gzipped; GitHub Pages serves it compressed), 40 MB on disk in
total. The engine dominates; the game's own content is the pack.

What was checked in headless Chromium (Playwright, SwiftShader WebGL): boot
reports zero data errors, the title screen renders, New night reaches the
tavern with its sprites, and a profile written to `user://` (saved from the
Settings screen) is read back after a page reload (IndexedDB). The console
shows no errors, only SwiftShader "GPU stall due to ReadPixels" performance
notes. Evidence: `production/qa/evidence/web/`.

## 5. Deploy to GitHub Pages

`.github/workflows/web-prototype.yml` (workflow name "Web build (GitHub
Pages)") runs on every push to `main` and on demand. In one job it exports:

| Site path | Source |
|---|---|
| `/` | the main game (repository root, preset `Web`) |
| `/feel-room/` | the feel prototype (`prototypes/feel-room-concept`, its own preset) |

and publishes both in a single Pages deployment. Godot and the web templates
are cached by version.

One-time repository setup: Settings > Pages > Source: GitHub Actions.

## 6. Desktop builds

No desktop preset exists yet. When one is added, give it the same include and
exclude filters as the Web preset; desktop keeps integer scaling by default
(ADR-0001).
