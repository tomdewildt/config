---
name: pr-review
description: Review a GitHub pull request or GitLab merge request with the code-review skill, show the comments, and post them as line comments after the user approves.
disable-model-invocation: false
---

## Your Task

Review a pull request (GitHub) or merge request (GitLab) and post the findings as comments on the lines they are about. Run the review with the `code-review` skill, then show every comment exactly as it will be posted. Post nothing before the user approves. The user can drop or change comments first.

## Arguments

- `<level>` (optional): `low`, `medium`, `high` or `max`, as in the `code-review` skill. Empty means `medium`.
- `<number>` (required): the PR or MR number or URL. If it is missing, ask for it.

## Steps

1. Detect the platform from `git remote get-url origin`:
   - `github.com` -> use `gh`.
   - `gitlab.com` or `gitlab.*` -> use `glab`.
   - Stop if neither matches.

2. Load the `code-review` skill and follow its steps 1 to 8 with the level and the PR or MR as target. Keep the head commit ID and, for GitLab, the `diff_refs` (`base_sha`, `start_sha`, `head_sha`) from its scope step.

3. Write each finding as a comment body:
   - The conventional comment from the `code-review` report, without the number and location line: `<label>: <subject>`, a blank line, then the text.
   - Add a suggestion block only when it fully fixes the issue. It replaces exactly the commented lines. Keep the exact indentation of the replaced lines (spaces or tabs, and how many), and add or remove indentation levels only when that is the fix.

4. Show the user the scope line, then every comment numbered, with its `file:line` and the body exactly as it will be posted. End with what did not run as planned, as in the `code-review` report. Ask: post all, or which to drop or change? Wait for the answer.
   - If nothing was found, say so and stop.

5. Post only the approved comments, one call per comment:
   - GitHub, on lines: `gh api repos/{owner}/{repo}/pulls/<number>/comments -f body=<body> -f commit_id=<head> -f path=<file> -F line=<end_line> -f side=RIGHT`. For a range, add `-F start_line=<start_line> -f start_side=RIGHT`.
   - GitHub, on a deleted file (`start_line` is `0`): the same call with `-f subject_type=file` instead of the line fields.
   - GitLab, on a line: `glab api --method POST projects/:id/merge_requests/<number>/discussions -f body=<body> -f "position[position_type]=text" -f "position[base_sha]=<base_sha>" -f "position[start_sha]=<start_sha>" -f "position[head_sha]=<head_sha>" -f "position[old_path]=<file>" -f "position[new_path]=<file>" -F "position[new_line]=<start_line>"`.
   - GitLab, on a deleted file (`start_line` is `0`): `glab mr note <number> -m <body>`, with the file path at the start of the body.

6. Report how many comments were posted, with the PR or MR URL. Name any comment that failed to post, with the error.
