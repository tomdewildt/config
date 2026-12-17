#!/bin/bash
set -euo pipefail
export CLICOLOR=0
export CLICOLOR_FORCE=0

# Usage
usage() {
    echo "Usage: "$0" <number>"
    echo ""
    echo "Examples:"
    echo "  $(basename "$0")        # Fetch MR for the current branch"
    echo "  $(basename "$0") 42     # Fetch MR !42"
    exit 1
}
if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    usage
fi

# Validate
if [ $# -gt 1 ] || { [ $# -eq 1 ] && ! [[ "$1" =~ ^[0-9]+$ ]]; }; then
    usage
fi

# Check if a MR number is provided or use default
if [ $# -eq 1 ]; then
    NUMBER="$1"
else
    NUMBER=$(glab mr view --output json | jq '.iid')
fi

# Fetch project path and encode it for API calls
REPO=$(git remote get-url origin | sed -E 's|.*gitlab\.com[:/]||' | sed 's|\.git$||')
REPO_ENCODED=$(printf '%s' "$REPO" | jq -Rr @uri)

# Fetch MR content
MR=$(glab api "projects/$REPO_ENCODED/merge_requests/$NUMBER" | jq '{
    number: .iid,
    title: .title,
    branch: .source_branch,
    sha: .sha,
    body: .description,
    url: .web_url
}')

# Fetch discussions
DISCUSSIONS=$(glab api "projects/$REPO_ENCODED/merge_requests/$NUMBER/discussions" --paginate | jq -s 'add // []')

# Build comments from discussions
COMMENTS=$(echo "$DISCUSSIONS" | jq '[
    .[] | select(.notes[0].system == false and .notes[0].position == null) | {
        id: .id,
        author: .notes[0].author.username,
        body: .notes[0].body,
        replies: [.notes[1:][] | {author: .author.username, body: .body}]
    }
]')

# Build threads from discussions
THREADS=$(echo "$DISCUSSIONS" | jq '[
    .[] | select(.notes[0].position != null and (.notes[0].resolved // false) == false) | {
        id: .id,
        file: (.notes[0].position.new_path // .notes[0].position.old_path // ""),
        line: (.notes[0].position.new_line // .notes[0].position.old_line // null),
        comments: [.notes[] | {author: .author.username, body: .body}]
    }
]')

# Combine MR content, comments, and threads
jq -n --argjson mr "$MR" --argjson comments "$COMMENTS" --argjson threads "$THREADS" '$mr + {
    comments: $comments,
    threads: $threads
}'
