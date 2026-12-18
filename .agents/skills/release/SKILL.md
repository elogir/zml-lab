---
name: release
description: Publish a ZML-Lab release. Takes the repo from wherever it stands to a published GitHub release (signed DMG plus the self-update archive and its signature): works out the version itself, bumps pubspec.yaml, runs the checks, tags, pushes after the user confirms and watches the release workflow. It finishes a half-done release rather than redoing it. Use when the user runs /release or asks to release, ship, tag or publish ZML-Lab.
---

# Release ZML-Lab

A release is an annotated `vX.Y.Z` tag on master whose message is the release's changelog. Pushing it runs `.github/workflows/release.yml`, which builds, code-signs and publishes three files: `ZML-Lab.dmg`, `zml-lab-macos.tar.gz` and `zml-lab-macos.tar.gz.sig`. It then adds Linux's, for x64 and arm64: the app with its signature (`zml-lab-linux-<arch>.tar.gz` and `.sig`) and the `zml-lab` command (`zml-lab-cli-linux-<arch>.tar.gz`). Installed apps update themselves to the latest release.

Rules for every step:
- Release from `master` only. Never force-push.
- Never move, delete or re-create a pushed tag. Fix forward with the next patch.
- Commits follow the repo's style: a subject line, a blank line, then prose wrapped at 72 columns.
- Commits carry no `Co-Authored-By` or "Generated with Claude Code" lines.
- Nothing committed names a private repository or says where the benchmarker is built. Write "built elsewhere" instead.
- The repo is public, so nothing committed reveals the maintainer's machine: no local paths, host names, or where keys, certificates or checkouts live. That holds for skill files, comments and commit messages too.

## 1. Where things stand

Run `scripts/status.sh`. It fetches origin's tags and changes nothing else. It reports:
- the branch, uncommitted files and how far the branch is ahead of or behind origin;
- the latest `v*` tag on origin and whether HEAD is tagged;
- what changed since that tag that needs a look: native assets and dependencies, the `zml-lab` command, home paths;
- pubspec's version and the next version;
- for the release in progress: the tag locally and on origin, its `release.yml` run, and the GitHub release's assets;
- the benchmarker library.

Resume at the first row that matches:

| State | Next |
|---|---|
| Not on master, or behind origin/master | Stop and ask |
| HEAD's tag is on origin and its release has all nine assets | Done: give step 7's report |
| HEAD's tag is on origin and its run is queued or in progress | Step 7 |
| HEAD's tag is on origin, and its run failed or there's no release | [references/recovery.md](references/recovery.md) |
| HEAD is tagged but the tag is only local | Step 6 |
| A release commit exists but isn't tagged yet | Tag it (end of step 5), then step 6 |
| No commits since the latest tag | Nothing to release: say so and stop |
| Otherwise | Steps 2 to 7 |

## 2. The prebuilt libraries

Releases are made with five prebuilt libraries (`native/README.md`):
- `native/libzmlbench.dylib` and `native/linux-<x64|arm64>/libzmlbench.so`, the perf benchmarker, a C library loaded over FFI. It is built elsewhere and copied in by hand. Never build it here.
- `native/linux-<x64|arm64>/libflutter_engine.so`, the engine the Linux command runs on. `tool/linux_engine.sh` builds it, on Linux. It must be from the same Flutter version as `flutter-version` in `release.yml`: when that changed since the last tag, these two must have changed too.

They are gitignored. Release CI ignores the local files. It downloads the builds pinned in the `.sha256` files from the repo's `zmlbench` pre-release, as assets named `<library>[-linux-<arch>]-<first 12 hex of the sha>`, and checks them against the pins (`tool/native_libs.sh fetch`).
- That pre-release and its `zmlbench` tag are a build input, not an app release, and the updater never sees them. Leave the tag alone.

`status.sh` compares each local file, its pin and the pre-release:
- **Same as the pin, and the asset is present:** current. CI will ship it.
- **Local file missing:** CI still ships the pin. Without `libzmlbench.dylib`, the bench_lib tests skip and a local build has no Perf tab.
- **Local file differs from the pin:** someone copied in another build. Ask the user whether it's the one to ship.
- **Asset missing from the pre-release:** CI's fetch step will fail. If the local file has the pinned sha, publish it (below). Otherwise ask the user for that build.

Nothing here shows whether the benchmarker's source has changed. If the user says it has, ask them for the new build's path; never guess one. To ship a new build:
1. Copy it to its place in `native/`, for each platform. Check that `lipo -archs` lists `arm64` for the macOS one.
2. Ask the user before running `tool/native_libs.sh publish`, because it uploads to GitHub. It adds the libraries that changed to the `zmlbench` pre-release and rewrites their `.sha256` pins.
3. Commit the `.sha256` file, saying what changed in the library.
4. Run step 3 in full, including the release build. A new native asset needs a full `flutter test` or `flutter run`, never a hot reload.

## 3. Checks

- `flutter analyze` and `flutter test` must pass. Report what skipped: the bench_lib tests skip without the library, and the run-format contract skips without `uv`.
- Also run `flutter build macos --release` when `status.sh` lists changes to native assets or dependencies since the last tag (`pubspec.yaml`, `pubspec.lock`, `hook/`, `native/`, `macos/`).
- When `status.sh` lists files under `zml-lab command changed`, check that the `zml-lab` skill (`.agents/skills/zml-lab/SKILL.md`) still tells the truth, even if it changed too. Agents use the command from it, without reading the help.
  - `flutter test` fails when the skill names a command, an option or a value that's gone, or leaves out a new command. It can't see the rest.
  - So read `git diff <latest tag> -- <those files>` next to the skill. Look for a new option worth telling, and for a default, a limit, an exit code or a wording that changed: the skill's table quotes what `analyze` says.
  - To see the help and try a command, build the app and run its binary through a symlink named `zml-lab`, with `HOME` set to an empty folder.
  - Fix the skill before tagging; it goes in with step 4's commits.
- If a check fails, fix it or stop. Never release over a failing check.

## 4. Commit what's left

1. Read `git log -5` for the style.
2. Group the uncommitted changes into commits.
3. Show each message to the user before committing.

Run `status.sh` again afterwards:
- it must report 0 files naming private repos;
- review every added line it lists with a home path, and keep only the app's own documented locations.

## 5. Version

Decide the version; don't ask the user for it. If HEAD is already tagged, keep that tag and go to step 6.

- **Patch** (`X.Y.Z+1`) by default, counting from the latest `v*` tag on origin.
- **Minor** (`X.(Y+1).0`) only when the commits since that tag clearly call for it: a changed file format, a removed feature, or a migration users will notice.
- **Major** only if the user asks.
- Tell the user, in one line, which you picked and why.

Make the release commit:
1. Set `version: X.Y.Z+N` in `pubspec.yaml`, using the build number `N` that `status.sh` prints. It is pubspec's previous build number + 1. The first time pubspec is used this way (its version doesn't match the latest tag), `N` is the count of `v*` tags + 1.
2. Change nothing else in that commit.
3. Subject: `ZML-Lab X.Y.Z`. Body: `pubspec version X.Y.Z+N, built by the vX.Y.Z tag.`
4. Show the message first, as in step 4.

Tag that commit with the changelog as the tag's message (below).

### Changelog

Every release must have a changelog. It is the annotated tag's message: `release.yml` publishes it as the GitHub release's notes (`--notes-from-tag`), so a tag made with any other message ships a release without one.

1. Read what changed: `git log --format='%h %s%n%n%b' <latest tag>..HEAD`.
2. Write the changelog in Markdown for people who use the app, not for its developers:
   - The first line is `ZML-Lab X.Y.Z`. Then a blank line, then one bullet per change a user would notice: what it does and where to find it in the app, in plain words.
   - Group bullets under bold labels (`**New**`, `**Changed**`, `**Fixed**`) when there are several kinds. Don't use `#` headings.
   - Fold the commits of one feature into a single bullet. Leave out the release commit, refactors, tests and changes to the release tooling, unless a user would notice them.
   - End with `**Full Changelog**: https://github.com/<owner>/<repo>/compare/<latest tag>...vX.Y.Z`, taking `<owner>/<repo>` from `gh repo view --json nameWithOwner -q .nameWithOwner`.
   - The repository rules above apply: it is public.
3. Show the changelog to the user together with the release commit's message, and use their corrections.
4. Write it to a file in the scratchpad, outside the repo, and tag with it:
   `git tag -a vX.Y.Z --cleanup=whitespace -F <file>`.
   `--cleanup=whitespace` keeps lines that start with `#`; git's default would drop them as comments.
5. Check the tag's message with `git tag -l -n100 vX.Y.Z` before pushing.

`release.yml` fails if the tag doesn't match pubspec's `X.Y.Z`. The bundle takes its version and build number from pubspec. `--dart-define=ZML_LAB_VERSION` comes from the tag; the updater reads it. Local builds don't have it, so they never update themselves.

## 6. Push

Confirm with the user first: "Push master and vX.Y.Z? Installed apps will update to it." Then push master before the tag:

```sh
git push origin master
git push origin vX.Y.Z
```

If a push fails or is cut off, check the remote before retrying:

```sh
git ls-remote origin refs/heads/master refs/tags/vX.Y.Z
```

## 7. Watch

```sh
gh run list --workflow release.yml --branch vX.Y.Z --limit 1   # the run's id
gh run watch <id> --exit-status
```

The run takes about 10 minutes, so run the watch in the background.

**On success**, run `gh release view vX.Y.Z` and report:
- the release URL;
- that its notes are the changelog. If they're missing (a tag made without one), set them with `gh release edit vX.Y.Z --notes-file <file>`. Never re-tag;
- each asset with its size: `ZML-Lab.dmg`, `zml-lab-macos.tar.gz` and `zml-lab-macos.tar.gz.sig`, then for both `x64` and `arm64` `zml-lab-linux-<arch>.tar.gz`, its `.sig` and `zml-lab-cli-linux-<arch>.tar.gz`, which the `linux` jobs add once the macOS app is out;
- the benchmarker build it ships (the pin's first 12 hex).

**On failure**, run `gh run view <id> --log-failed`. Report the failing step and its log lines, then the likely cause: signing secrets, the code-signing requirement, the runner, or the pinned library missing. Then follow [references/recovery.md](references/recovery.md). The keys and certificate are described in [references/signing.md](references/signing.md).
