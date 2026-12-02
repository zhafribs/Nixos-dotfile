if status is-interactive
    set -g fish_greeting ""
    fastfetch
end

# uv tool installs (graphify, specify) and other user binaries.
fish_add_path ~/.local/bin
