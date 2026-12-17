---
name: pr-fix
description: Get an open GitHub pull request or GitLab merge request green. Validate reviewer comments and diagnose failed CI jobs against the code, make one fix plan, apply the approved fixes and draft replies. Never posts without being asked.
disable-model-invocation: false
---

## Your Task

Get an open pull request (GitHub) or merge request (GitLab) ready to merge. Collect the open reviewer comments and the failed CI jobs, check each one against the current code, and make one plan to fix them. Do not fix every comment blindly: a comment can be wrong, or based on code that has changed since. Apply only the fixes the user approves, and draft a reply for each comment worth one. Post nothing unless the user asks. Ask follow-up questions when you need more information to decide.

## Arguments

- `<scope>` (optional): `comments`, `ci`, or both. Empty means both.
- `<number>` (optional): the PR or MR number, or a URL to take the number from. Empty means the PR or MR of the current branch.

## Steps

1. Collect the comments and CI jobs with the scripts in the `scripts/` folder of this skill. Each script detects GitHub or GitLab from the `origin` remote, and without a number it uses the PR or MR of the current branch. Run both in one shell call:
   - Unless the scope is `ci`: `scripts/fetch-pr-content.sh [<number>]`. It returns the PR or MR text, the general comments, the review bodies (GitHub) and the unresolved threads on lines, with their replies. Resolved threads and system notes are already left out.
   - Unless the scope is `comments`: `scripts/fetch-pr-pipeline.sh [<number>]`. It returns only the jobs that failed and the jobs that are still running. GitLab jobs that are allowed to fail are already left out.
   - If a script finds no open PR or MR, say so and stop.

2. Check the working tree against the `branch` and `sha` in the output:
   - If the current branch is not `branch`, stop and tell the user to switch to it. Do not switch branches yourself.
   - If `HEAD` is not `sha`, say so: the local branch is behind or ahead of the remote, and the comments and jobs belong to `sha`.

3. Check each comment against the current code:
   - Name its type: issue, suggestion, nitpick, question, todo, chore, or another conventional comment label.
   - Read the code it is about. For an outdated thread, check whether the current code still has the problem.
   - Decide whether it is valid and actionable, partly valid, or wrong. Give the reason, with the line that shows it.

4. Diagnose each failed job. Name the jobs that are still running in the plan, without waiting for them.
   - Read the end of its log with `scripts/fetch-pr-pipeline.sh --logs <job-id>`: the last 200 lines, without color codes and timestamps. When the cause is not in that part, read further back with `--before <before>`, using the `before` value of the previous result. `--limit <n>` changes the number of lines.
   - Name the type: build error, test failure, lint error, type check, security scan, or another.
   - Read the code the error points at. Decide whether the cause is the code, a flaky test or the CI infrastructure, or the CI configuration. Give the reason, with the log line that shows it.

5. Show one fix plan and wait for approval:
   - One item per comment and per failed job: where it comes from (the author and `file:line`, or the job name), the verdict with its reason, and the fix, or "no change" with the reason.
   - When several comments or jobs have the same cause, make one item for them.
   - Below the plan, draft a reply for each comment worth one, following Reply Style.
   - Ask the user which fixes to apply. Wait for the answer.

6. Apply the approved fixes:
   - Fix the cause, not the symptom. A failed check is fixed when the check passes for the right reason, not when it is skipped or switched off.
   - When the project can run the failed check locally (the test, lint or type check command from the job), run it and confirm that it passes.
   - Do not commit or push. The user commits with the `commit` skill.

7. Report:
   - What changed, per plan item, and which checks you ran locally with their result.
   - The final draft replies, updated for the fixes you applied.
   - Items you did not fix, with the reason.

8. Post the replies only when the user explicitly asks ("post the replies"), and only the ones they approve:
   - GitHub, in a thread: `gh api repos/{owner}/{repo}/pulls/<number>/comments/<id>/replies -f body=<reply>`, with the `id` of the thread.
   - GitHub, to a general comment or a review: `gh pr comment <number> --body <reply>`.
   - GitLab: `glab api --method POST projects/:id/merge_requests/<number>/discussions/<id>/notes -f body=<reply>`, with the `id` of the thread or comment.

## Additional Resources

### Reply Style

- Be short. When you fixed something, say what and stop. When a comment is wrong, use 1 or 2 sentences.
- Lead with technical substance. When a comment is wrong or incomplete, say why plainly.
- Sound natural, without engineering jargon. When a reviewer might have to look a word up, use plain words. Do not polish the reply too much.
- Avoid bot-like phrasing: no marketing tone, no em dashes, and do not restate the reviewer's comment before answering.
- Mention files, functions and symbols bare. Use backticks only when they really help.

Examples:

> Only ever counts up here since it's incremented in order, so it can't go backwards.

> Changed it!

> Fixed!
