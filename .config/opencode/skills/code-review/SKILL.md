---
name: code-review
description: Review code changes for bugs and cleanups at low, medium, high or max effort, using finder and verifier subagents from medium up. Reports numbered conventional comments; never edits files.
disable-model-invocation: false
---

## Your Task

Review a code change and report what its author should fix: bugs first, then cleanups and rule violations. Run the review at the level the user asked for. At `low` you review the diff yourself. From `medium` up you coordinate subagents: `review-finder` looks for candidates from one angle each, and `review-verifier` checks them. You gather the diff, start the subagents, merge their results and write the report. Never edit files, and keep git read-only.

## Arguments

- `<level>` (optional): `low`, `medium`, `high` or `max`. Empty means `medium`. When the first word looks like a level with a typo (e.g. "hihg"), use the level it most likely means and say so in one line. When it is not clear which level was meant, stop and ask.
- `<target>` (optional): everything after the level, in the user's own words (e.g. "only my uncommitted changes", "the last 2 commits", "src/auth", "PR 42"). Empty means the current branch plus uncommitted and untracked changes.

## Steps

1. Determine the scope and get the diff:
   - Pass `--no-pager` to every git command. Keep git read-only: do not modify files, branches, the index or other git state. Fetching is allowed, because it does not change the working tree or any branch.
   - Get the diff unabridged. When the shell shortens command output (RTK), run the git commands as `rtk bypass git ...`.
   - Match the target to a diff from Targets. Follow the request literally: do not widen it to the whole branch when the user asked for a narrower part.
   - The default base is the merge base of `HEAD` and the default branch: `origin/HEAD`, falling back to `origin/main`, then `main`. Do not use `@{upstream}`: for a pushed feature branch it hides the branch's own commits.
   - Note the full commit ID of the reviewed version, and whether the working tree contains it. When it does not (a PR, MR, branch or commit that is not checked out), subagents must read files with `git show <commit>:<path>` instead of from disk.
   - Leave out lockfiles and other files a tool writes (snapshots, build output). Name them in one line.
   - If the diff is empty, say so and stop. Do not start subagents.
   - Write the scope line for the report: the target, the base, and whether uncommitted and new files are included (e.g. "Reviewed branch `feature/x` against `main` (3 commits), plus 2 uncommitted files and 1 new file.").

2. At `low`, review the diff yourself, then go to step 8:
   - Read only the diff hunks, not full files. Skip test and fixture hunks (`test/`, `spec/`, `__tests__/`, `*_test.*`, `*.test.*`, `fixtures/`, `testdata/`).
   - Report bugs that the hunk alone shows: inverted or wrong conditions, off-by-one errors, null or undefined dereferences where adjacent lines show the value can be absent, removed guards, falsy-zero checks, missing `await`, wrong-variable copy-paste, and errors swallowed in a catch that should propagate. Also report new code that duplicates a helper visible in the diff, and dead code the diff leaves behind.
   - Do not report style, naming, performance, missing tests, or anything outside the hunk.
   - Be certain: nothing checks these findings after you. Investigate before you report. Do not invent hypothetical problems: if an edge case matters, explain the realistic scenario in which it breaks.
   - If the first pass finds fewer than 4 problems, do one more pass over the largest changed file and any removed code blocks. Report only real defects; do not pad the list.
   - Label each finding as in the `review-finder` agent: `issue(blocking)`, `issue(non-blocking, pre-existing)`, `suggestion(non-blocking)` or `nitpick(non-blocking)`.

3. Check that you can start subagents. If the `subagent` tool is missing or denied, stop and tell the user why: the tool is not available to this agent, a permission rule denies it, or this command runs as a subagent itself. Do not fall back to a single-pass review.

4. Find candidates: start one `review-finder` per angle of the level from Levels, all in one response. Write each task with the finder template from Subagent Tasks, with the angle's text from Angles.
   - Subagents run in the background. After starting them, end your response. Each result arrives as a separate message; continue only when every finder has reported or failed.
   - When a finder fails, start it once more with the same task. When it fails again, run that angle yourself and note it for the report.

5. Merge duplicates across all angles:
   - Two candidates are duplicates when they describe the same underlying defect or cost, even at different lines in the same flow. For example, a removed guard and the dereference it protected are one defect.
   - Two candidates that flag the same line for different reasons are not duplicates. Keep both.
   - The same mistake in several places is one candidate: keep one and name the other places in its summary.
   - From each group of duplicates, keep the candidate with the most concrete failure scenario. Break ties by correctness angles before others, then by the label order of step 8.

6. Verify the candidates with `review-verifier`. Write each task with the verifier template from Subagent Tasks.
   - `medium`: one verifier per candidate, precision stance.
   - `high` and `max`: one verifier per angle, checking all remaining candidates of that angle, recall stance.
   - Start all verifiers in one response and wait for every result, as in step 4.
   - When a verifier fails, start it once more. When it fails again, keep its candidates and mark them `unverified`.
   - Drop candidates with verdict `refuted`. Keep `confirmed`, `plausible` and `unverified`. When a verifier gives a `label`, use it.

7. At `max`, sweep for gaps:
   - Start one `review-finder` with the finder template from Subagent Tasks and the sweep angle from Angles. Fill in the kept findings with their verdicts, and the refuted candidates.
   - Drop its candidates that duplicate a kept finding. Never drop a kept finding.
   - Verify the rest with one verifier, recall stance, as in step 6.

8. Rank the findings and cut them to the cap:
   - Sort by label, in this order: `issue(blocking)`, `issue(non-blocking, pre-existing)`, `suggestion(non-blocking)`, `nitpick(non-blocking)`.
   - Within one label, `confirmed` comes before `plausible`, and `plausible` before `unverified`.
   - Keep at most the level's cap from Levels, cutting from the bottom. Do not invent findings to reach the cap.

9. Write the report:
   - Start with the scope line from step 1. When nothing was found, add one line saying no problems were found.
   - List the findings as numbered conventional comments, in ranked order:

     ```
     **1.** `src/auth/session.ts:42-44`
     issue(blocking): Session token is compared with == instead of a constant-time check

     An attacker who can time login requests can recover the token byte by byte. Fix: compare with `crypto.timingSafeEqual`.
     ```

   - Use a single line number when the finding is on one line, and only the path for a deleted file. Add `not sure` to the decorations of a `plausible` finding and `unverified` to an `unverified` one, e.g. `issue(blocking, not sure):`.
   - Keep each comment to one paragraph, with no code fragment longer than 3 lines. Write it following the Output Format rules in `AGENTS.md`: for a reader without context, in plain language, matter-of-fact. Be direct about why something is a bug, and name the scenarios, environments or inputs it needs, so the reader sees at once that the severity depends on them. Do not overstate severity. No flattery, and no comments that do not help the reader.
   - End with what did not run as planned, only when something did not: angles a finder failed on and you ran yourself, the number of `unverified` findings, the number of findings cut by the cap, and files left out as lockfiles or generated files.

## Additional Resources

### Targets

The diff for each kind of target, for step 1:

- No target: the current branch plus uncommitted and untracked changes. Run `git diff <base>`, which shows committed and uncommitted changes in one diff. Add each untracked file from `git ls-files --others --exclude-standard` with `git diff --no-index /dev/null <path>`.
- Uncommitted changes: `git diff HEAD`, plus the untracked files as above. Leave out committed branch changes.
- Staged changes: `git diff --cached`.
- GitHub pull request (number or URL):
  1. `gh pr view <number> --json baseRefName,headRefOid` for the base branch and head commit.
  2. `git fetch origin <baseRefName>`.
  3. If `HEAD` is the head commit, diff from the merge base of `origin/<baseRefName>` and `HEAD` to `HEAD`.
  4. Otherwise `git fetch origin pull/<number>/head`, then diff from the merge base of `origin/<baseRefName>` and the head commit to the head commit.
- GitLab merge request (number, `!number` or URL):
  1. `glab mr view <number> --output json` for `target_branch` and the head commit (`diff_refs.head_sha`, or `sha`).
  2. `git fetch origin <target_branch>`.
  3. If `HEAD` is the head commit, diff from the merge base of `origin/<target_branch>` and `HEAD` to `HEAD`.
  4. Otherwise `git fetch origin merge-requests/<number>/head`, then diff from the merge base of `origin/<target_branch>` and the head commit to the head commit.
- Branch: from the merge base of the default branch and that branch, to that branch.
- Commit: `git diff <sha>~1 <sha>`. Range: `git diff <range>`.
- File or folder: the no-target diff limited with `-- <path>`, and only untracked files under that path.
- Any other description (e.g. "last 2 commits", "uncommitted changes in src/"): run the matching read-only `git diff`.

`git diff --no-index` exits with code 1 when it finds differences; that is expected.

### Levels

- `low`: you alone, no subagents. Diff hunks only. Cap 4.
- `medium`: angles line scan, removed behavior, cross file, reuse, simplification, efficiency, altitude and conventions. Up to 6 candidates per angle. Precision stance. One verifier per candidate. Cap 8.
- `high`: the same angles as `medium`. Up to 6 candidates per angle. Recall stance. One verifier per angle. Cap 10.
- `max`: the `medium` angles plus language pitfalls and wrapper and proxy. Up to 8 candidates per angle. Recall stance. One verifier per angle, then the sweep. Cap 15.

Stance texts, for the finder task:

- Precision (`medium`): "You are reviewing for precision at medium effort: every finding you surface should be one a maintainer would act on."
- Recall (`high`): "You are reviewing for recall at high effort: catch every real bug a careful reviewer would catch in one sitting. At this level, catching real bugs matters more than avoiding false positives. Err on the side of surfacing."
- Recall (`max`): "You are reviewing for recall at maximum effort: catch every real bug. At this level, catching real bugs matters more than avoiding false positives, because a missed bug ships. Err on the side of surfacing."

### Subagent Tasks

Write every task with these templates, exactly: the same sections, in the same order, with the same headings. Fill in the parts in angle brackets. Leave out a section only where the template says so.

The finder task:

````markdown
## Stance

<the stance text of the level from Levels>

## Angle

<name> (<kind>)

<the angle's text from Angles>

## Limit

Up to <number> candidates.

## Checkout

<either "The reviewed version is checked out. Read files from disk." or "The reviewed version is not checked out. Read files with `git --no-pager show <commit>:<path>`, using commit <full commit ID>.">

## Known findings

<sweep only, leave out otherwise: one line per kept finding, `file:start_line-end_line` [<verdict>] <subject>, or "(none)">

## Refuted candidates

<sweep only, leave out otherwise: one line per refuted candidate, `file:start_line-end_line` <subject>, or "(none)">

## Diff

```diff
<the complete diff>
```
````

The verifier task:

````markdown
## Stance

<precision at `medium`, recall at `high` and `max`>

## Candidates

### <number>. `<file>:<start_line>-<end_line>` (<kind>)

- Label: <label>
- Subject: <subject>
- Summary: <summary>
- Failure scenario: <failure scenario>

<one such subsection per candidate, numbered from 1>

## Checkout

<as in the finder task>

## Diff

```diff
<the complete diff>
```
````

The kind of a candidate is the kind of the angle that found it: `correctness`, `cleanup` or `rules`.

### Angles

#### Line Scan (correctness)

Read every hunk in the diff, line by line. Then read the enclosing function for each hunk. Bugs in unchanged lines of a touched function are in scope, because the change re-exposes them or fails to fix them. For every line, ask what input, state, timing or platform makes the line wrong. Look for inverted or wrong conditions, off-by-one errors, null or undefined dereferences, missing `await`, falsy-zero checks, wrong-variable copy-paste, errors swallowed in a catch, unescaped regex metacharacters, unreachable code paths and race conditions. Also look for security issues: injection, authentication or authorization bypass, and data exposure.

#### Removed Behavior (correctness)

For every line that the diff deletes or replaces, name the invariant or behavior that the line enforced. Then search the new code for the place that re-establishes that invariant. If you can't find it, report a candidate: a removed guard, a dropped error path, a narrowed validation, or a deleted test that covered a real case.

#### Cross File (correctness)

For each function that the diff changes, search for its callers. Check whether the change breaks a call site: a new precondition, a changed return shape, a new exception, or a timing or ordering dependency. Also check the callees: does another change in the same diff make a call unsafe? If the change alters behavior, report it, especially when the change may be unintentional.

#### Language Pitfalls (correctness, `max` only)

Scan for the classic pitfalls of the diff's language and framework. Examples: JavaScript falsy-zero, `==` coercion, and closures that capture a loop variable; Python mutable default arguments and late-binding closures; Go nil-map writes and range-variable capture; SQL injection; time zone and DST drift; float equality. Report each instance that the diff introduces.

#### Wrapper and Proxy (correctness, `max` only)

Apply this angle when the diff adds or changes a type that wraps another type, such as a cache, proxy, decorator or adapter. Check that every method routes to the wrapped instance, not back through a registry, session or global. For example, a caching provider that holds a `delegate` field but resolves IDs with `session.get(...)` instead of `delegate.get(...)` re-enters the cache or recurses. Also check that the wrapper forwards every method that its callers use. If the diff has no wrapper types, return no candidates.

#### Reuse (cleanup)

Report new code that re-implements something the codebase already has. Search shared and utility modules and the files next to the change. Name the existing helper to call instead.

#### Simplification (cleanup)

Report unnecessary complexity that the diff adds: redundant or derivable state, copy-paste with small variations, deep nesting, and dead code left behind. Name the simpler form that does the same job.

#### Efficiency (cleanup)

Report wasted work that the diff introduces: redundant computation, repeated I/O, independent operations that run in sequence, and blocking work added to startup or hot paths. Also report long-lived objects built from closures or captured environments: they keep the whole enclosing scope alive, which leaks memory when that scope holds large values. Prefer a class or struct that copies only the fields it needs. Name the cheaper alternative. Quadratic work on data without a size limit, one query per item in a loop, and blocking I/O on a hot path are bugs: label them `issue`. Label other efficiency findings `suggestion(non-blocking)`.

#### Altitude (cleanup)

Check that each change fixes the root cause at the right depth instead of patching a symptom. Special cases added to shared infrastructure are a sign that the fix is not deep enough. When a simpler, more general change to the underlying mechanism would remove the special case, name that change.

#### Conventions (rules)

Find the `AGENTS.md` files that govern the changed code: the one at the repository root and one in each parent folder of a changed file. An `AGENTS.md` applies only to files in or below its folder. Read each one that exists, then check the diff for clear violations of its rules. Report a violation only when you can quote the exact rule and the exact line that breaks it. Do not report style preferences or the "spirit" of a file. Check that the code actually breaks the rule: some violations are fine when they are the simplest option. In the summary, cite the `AGENTS.md` path with the line range of the rule, and quote the rule. If no `AGENTS.md` applies, return no candidates.

#### Sweep (correctness, `max` only)

You are a fresh reviewer looking for defects that earlier reviewers missed. The task lists the kept findings and the refuted candidates. A finding marked `unverified` was not checked: if it names the wrong line or mechanism, report the real defect. Do not report a refuted claim again, but if a refuted candidate pointed near a real defect with the wrong line or mechanism, report the real defect. Read the diff and the enclosing functions again, and look only for defects that the kept findings do not cover. Focus on what a first pass tends to miss: moved or extracted code that dropped a guard or anchor; second-tier pitfalls, such as a dataclass default evaluated once, `hash()` non-determinism, a smaller lock scope, or a predicate method with side effects; setup and teardown asymmetry in tests; and flipped configuration defaults. If you find nothing new, return no candidates.
