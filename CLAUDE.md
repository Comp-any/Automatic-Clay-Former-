# Notes for Claude

## Where this repository lives

Since 2026-10-31 it's **github.com/Comp-any/Automatic-Clay-Former-** (moved from demonic69/Automatic-Clay-Former-;
git still forwards the old address). Use the new name in `gh api repos/...` calls: the old one answers with a redirect
to `repositories/<id>`, which the session's proxy refuses ("Numeric-ID repository paths ... are not supported").

A session that has the old demonic69 copy attached can't attach the Comp-any one (add_repo: "a different
repository named ... is already attached"), so it has no API access to it: pushing still works through the old
address, and the public pages (`https://github.com/Comp-any/Automatic-Clay-Former-/actions`, `/releases`) can be
read with WebFetch. Start a new session with Comp-any/Automatic-Clay-Former- as its source for full access.

## Don't assume something is blocked: try it

Before telling the user you can't do something (publish, trigger a workflow, push, read results), try it.
Only say it's blocked after an actual call was refused, and quote the error.

On 2026-10-20 Claude told the user it couldn't publish their Mod DB Uploader app because two other GitHub
calls had been refused. It never tried. `gh workflow run` then worked on the first try.

What was tested from a Claude session on 2026-10-20 (this can change, so still try first):

| Works | Refused by the session's proxy |
|---|---|
| `git push` to branches, including `main` | Repository settings writes (`gh api -X PATCH repos/...`, e.g. changing the default branch) |
| | Pushing a tag (`git push origin v2.0.0`: HTTP 403), and making one through the API (`POST repos/.../git/refs`: "Write access to this GitHub API path is not permitted through this proxy"). Publish through the workflow instead (below) |
| `gh workflow run` (workflow_dispatch) | `repos/.../actions/permissions` |
| Reading runs, jobs and steps: `gh api repos/.../actions/runs`, `.../runs/<id>/jobs`, `gh run watch <id> --interval 60` (see below) | Job logs and artifact downloads: they redirect to `*.blob.core.windows.net`, which is blocked |
| Check-run annotations: `gh api repos/.../check-runs/<job id>/annotations` | GraphQL (`gh repo view`, `gh pr list`, `gh release download`): use `gh api` REST calls instead |
| Downloading a release file: `gh api -H "Accept: application/octet-stream" repos/.../releases/assets/<asset id> > file` | |
| GitHub itself (`git clone`, `github.com`) | NuGet, `cdn.vintagestory.at`, apt and Microsoft's .NET downloads: the workspace has no .NET SDK, so builds happen on GitHub Actions |

## Waiting for CI without using up GitHub's limit

Wait for a run with `gh run watch <run id> --interval 60 --exit-status`, never with the default. The default refreshes
every 3 seconds, and while a run is in progress each refresh reads the run, its jobs, the workflow and annotations:
14 API requests in 10 seconds when measured on 2026-11-03, about 5,000 an hour. A session's GitHub requests go
through the Claude GitHub App as demonic69, and GitHub counts them against the account's personal 5,000 an hour, which
the user's own tokens share (the Mod DB Uploader app, Vintage Auto Update in the game). On 2026-11-03 sessions waiting
on builds used it up twice, and the app stopped working until the reset. `--interval 60` is about 300 an hour and
needs no `sleep`.

- Take the run id from the URL `gh workflow run` prints; don't poll `actions/runs` for it.
- Never spin an `until` loop on `gh api` (or `git ls-remote`): it asks as fast as it can. Wait on the run instead.

## Building and reading CI results

GitHub Actions (`.github/workflows/build.yml`) builds every push against the official Vintage Story server
files, checks the texts (`tools/check_lang.py`: every text the code or `vintagedoctor.json` uses is in `en.json` with the
right number of `{n}`, no character the game's font can't draw (`tools/game-font-chars.txt`, a copy of Base's; `// font-ok: why`
on a line lets it be, as for the card marks Vintage Doctor reads and draws itself), no `<word>` the game would take for a tag) and what gets published (`tools/check_release.py`: only modinfo.json keys the game knows,
demonic69 first, the release notes' version, and with `--zip` the zip's name and contents; the csproj reads the version
from modinfo.json), then runs the self tests on a real server, twice in the same world: the mod alone, and with Vintage
Doctor beside it. Everything is pushed to the branch **`ci-results-<branch>`** (build.log, `alone/` and `doctor/` with
summary.txt, verdict.txt and the server's logs, doctor-version.txt, the zip): `git fetch origin ci-results-<branch>` then
`git show FETCH_HEAD:doctor/summary.txt`.
That works even when the API can't reach this repository (see above). Failed checks are annotations on the run too.

**The self tests** (2027-01-01) are a mod of their own, `tests/`, that `tools/harness` (Base's, as are `smoke.sh` and
`modcfg.py`: change those in Base, then sync) runs with `/selftest`. Neither is ever in the release; `build.sh` checks the zip.
Lua tests are in `tests/assets/automaticclayformertests/config/selftest/`: `planner.lua` (recipes that can't be finished),
`server.lua` (the server's switch, its settings file, what Vintage Doctor answers at the console), `mod.lua`. C# is in `tests/src/`:
`PlannerTests.cs` (every clay forming recipe of the game, also with only the 1x1 tool, and 500 random shapes), `DoctorTests.cs`
(no error of the mod in the whole log; a test that causes one on purpose says so with the note it looks for). In a session
with Base: `tools/server/try.py <this folder> [doctor] [only="words"]`, and `tools/before-push.py <this folder> doctor` before a push.

**Vintage Doctor** (`src/DoctorBridge.cs`, `assets/automaticclayformer/config/vintagedoctor.json`): over the event bus
only, no DLL reference. Its API is in the private repo Comp-any/Vintage-Doctor, `docs/api.md`. A new check needs a line
in the test "doctor: what Vintage Doctor says about the mod" (`server.lua`) when the server can show it; the player's half (the window, client cards and fixes)
can't be run in CI, so ask the user to look.

**Publishing:** a push to `main` whose `modinfo.json` version has no release yet publishes it by itself once it has
built and passed the tests (tag `v` + the version, the zip, `RELEASE_NOTES.md` as the notes). So publishing a new
version is: raise the version, update `RELEASE_NOTES.md`, push to `main`. Running the workflow with `release=true`
(`gh workflow run build.yml -R Comp-any/Automatic-Clay-Former- --ref main -f release=true`) also publishes, and
replaces the zip of an existing release.

**Always publish each new version** once its build and tests pass, without asking first (the user's
instruction, 2026-10-20). The one exception: if you asked the user a question about that work and they haven't
answered, wait for the answer. Bump the version in `modinfo.json` and update `RELEASE_NOTES.md` first.
