#!/bin/bash
set -euo pipefail
export CLICOLOR=0
export CLICOLOR_FORCE=0

# Usage
usage() {
    echo "Usage: "$0" <number>"
    echo ""
    echo "Examples:"
    echo "  $(basename "$0")        # Fetch PR for the current branch"
    echo "  $(basename "$0") 42     # Fetch PR #42"
    exit 1
}
if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    usage
fi

# Validate
if [ $# -gt 1 ] || { [ $# -eq 1 ] && ! [[ "$1" =~ ^[0-9]+$ ]]; }; then
    usage
fi

# Check if a pr number is provided or use default
if [ $# -eq 1 ]; then
    NUMBER="$1"
else
    NUMBER=$(gh pr view --json number --jq '.number')
fi

# Fetch repo name
REPO=$(gh repo view --json nameWithOwner --jq '.nameWithOwner')

# Fetch pr content
PR=$(gh pr view "$NUMBER" --json number,title,body,url,headRefName,headRefOid,comments --jq '{
    number: .number,
    title: .title,
    branch: .headRefName,
    sha: .headRefOid,
    body: .body,
    url: .url,
    comments: [.comments[] | select(.authorAssociation != "NONE") | {author: .author.login, body: .body}]
}')

# Fetch reviews
REVIEWS=$(gh api "repos/$REPO/pulls/$NUMBER/reviews" --paginate --jq '[.[] | select(.body != "") | {
    author: .user.login,
    state: .state,
    body: .body
}]' | jq -s 'add // []')

# Fetch threads
QUERY='query($owner: String!, $name: String!, $number: Int!, $endCursor: String) {
    repository(owner: $owner, name: $name) {
        pullRequest(number: $number) {
            reviewThreads(first: 100, after: $endCursor) {
                pageInfo { hasNextPage endCursor }
                nodes {
                    isResolved
                    isOutdated
                    path
                    line
                    comments(first: 100) { nodes { databaseId author { login } body } }
                }
            }
        }
    }
}'
THREADS=$(gh api graphql --paginate -F owner="${REPO%/*}" -F name="${REPO#*/}" -F number="$NUMBER" -f query="$QUERY" \
    --jq '.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved | not) | {
        id: .comments.nodes[0].databaseId,
        file: .path,
        line: .line,
        outdated: .isOutdated,
        comments: [.comments.nodes[] | {author: .author.login, body: .body}]
    }' | jq -s '.')

# Combine pr content, reviews, and threads
jq -n --argjson pr "$PR" --argjson reviews "$REVIEWS" --argjson threads "$THREADS" '$pr + {
    reviews: $reviews,
    threads: $threads
}'
