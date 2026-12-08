sources=()
paths=(
    "$HOME/.docker/bin"
    "$HOME/.lmstudio/bin"
    "$HOME/.local/bin"
    "$HOME/.gem/ruby/4.0.0/bin"
    "$HOME/.go/bin"
    "/opt/homebrew/opt/go@1.21/bin"
    "/opt/homebrew/opt/node@24/bin"
    "/opt/homebrew/opt/postgresql@18/bin"
    "/opt/homebrew/opt/ruby/bin"
    "/opt/homebrew/opt/rustup/bin"
    "/opt/homebrew/bin"
    "/opt/homebrew/sbin"
)

for file in "${sources[@]}"; do
    if [ -f "${file}" ]; then
        source "${file}"
    fi
done

for dir in "${paths[@]}"; do
    if [ -d "${dir}" ] && [[ $PATH != *"${dir}"* ]]; then
        PATH="${dir}:$PATH"
    fi
done
