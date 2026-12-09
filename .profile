sources=()
paths=(
    "$HOME/.bun/bin"
    "$HOME/.docker/bin"
    "$HOME/.duckdb/cli/latest"
    "$HOME/.lmstudio/bin"
    "$HOME/.local/bin"
    "$HOME/.opencode/bin"
    "$HOME/.gem/ruby/4.0.0/bin"
    "$HOME/.go/bin"
    "/opt/go/bin"
)

if [ -n "$BASH_VERSION" ]; then
    if [ -f "$HOME/.bashrc" ]; then
        . "$HOME/.bashrc"
    fi
fi

for path in "${sources[@]}"; do
    if [ -f "${path}" ]; then
        source "${path}"
    fi
done

for path in "${paths[@]}"; do
    if [ -d "${path}" ] && [[ $PATH != *"${path}"* ]]; then
        PATH="$PATH:${path}"
    fi
done
