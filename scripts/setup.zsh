#!/bin/zsh

set -e

check() {
    command -v git > /dev/null || { echo "Git not installed."; exit 1; }
    command -v stow > /dev/null || { echo "GNU Stow not installed."; exit 1; }

    # Stow before 2.4 ignores --no-folding for --dotfiles packages: it links all of ~/.config to the
    # repo (so files later written there land in the repo), then aborts on stow-local.
    # `stow --version` prints e.g. "stow (GNU Stow) version 2.4.1": take the last word of the first line.
    local stow_version=$(stow --version)
    stow_version=${${stow_version%%$'\n'*}##* }
    autoload -Uz is-at-least
    is-at-least 2.4 "$stow_version" || { echo "GNU Stow $stow_version is too old, 2.4 or later is required."; exit 1; }
}

check

# Resolve the repo root from this script's real path (`:A` follows symlinks), so the script works
# from any cwd and from any directory inside the repo. It is not a dotfiles repo when the script is
# piped in (`curl ... | zsh`): $0 is then the shell itself and resolves to the cwd.
repo_root=$(git -C "${0:A:h}" rev-parse --show-toplevel 2> /dev/null) || true

# Bootstrap for `curl ... | zsh`: clone the repo if needed, then re-run the setup script from the clone.
if [[ ! -f "$repo_root/stow/dot-zshenv" ]]; then
    dest="${DOTFILES_HOME:-$HOME/.dotfiles}"
    if [[ -d $dest ]]; then
        echo "Dotfiles already installed in $dest"
    else
        echo "Install dotfiles"
        git clone https://github.com/arthurc0102/dotfiles.git "$dest"
    fi

    # When piped, stdin is still the curl pipe, holding the rest of this script: anything that reads
    # stdin later (an installer's question, a sudo password) would read script text instead of the
    # keyboard. Hand the re-run the terminal instead, but only if /dev/tty opens: without a terminal
    # (Docker, CI) a failed redirect on exec would abort the script, so keep stdin as it is there.
    script="$dest/scripts/setup.zsh"
    if [[ ! -t 0 ]] && { : < /dev/tty } 2> /dev/null; then
        exec zsh "$script" < /dev/tty
    fi
    exec zsh "$script"
fi

# Export before sourcing dot-zshenv, which only defaults DOTFILES_HOME to ~/.dotfiles when it is unset.
export DOTFILES_HOME=$repo_root
source "$DOTFILES_HOME/stow/dot-zshenv"  # Load variables, like XDG etc.

install_uv() {
    if command -v uv > /dev/null; then
        echo "Skip uv installation because it is already installed"
    else
        echo "Install uv"
        curl -LsSf https://astral.sh/uv/install.sh | sh
    fi
}

install_mise() {
    if command -v mise > /dev/null; then
        echo "Skip mise installation because it is already installed"
    else
        echo "Install mise"
        curl https://mise.run | sh
    fi
}

install_vite_plus() {
    if command -v vp > /dev/null; then
        echo "Skip Vite+ installation because it is already installed"
    else
        echo "Install Vite+"
        curl -fsSL https://vite.plus | bash
    fi

    # The Vite+ installer always writes its own `. "<env>"` line into $ZDOTDIR/.zshenv.
    # Our ~/.zshenv (dot-zshenv) already sources the env file, and $ZDOTDIR/.zshenv would only be read
    # by shells that inherit ZDOTDIR (e.g. nested shells), re-prepending the Vite+ bin to PATH, so remove it.
    # Use `if` instead of `[[ ]] && rm`: a false test would be the function's exit status and abort under `set -e`.
    if [[ -f "$ZDOTDIR/.zshenv" ]]; then
        rm -vf "$ZDOTDIR/.zshenv"
    fi
}

install_doom_emacs() {
    if [[ -d $XDG_CONFIG_HOME/emacs ]]; then
        echo "Skip doom emacs installation because it is already installed"
    else
        echo "Install doom emacs"
        git clone --depth 1 https://github.com/doomemacs/doomemacs $XDG_CONFIG_HOME/emacs
        # --force (a global flag, so it goes before the subcommand) auto-accepts every prompt,
        # e.g. "Generate an envvar file?" in install, so the setup never waits for input.
        $XDG_CONFIG_HOME/emacs/bin/doom --force install
        $XDG_CONFIG_HOME/emacs/bin/doom --force sync
        ln -svf $XDG_CONFIG_HOME/emacs/bin/doom $HOME/.local/bin/doom
    fi
}

disable_go_telemetry() {
    if [[ $(uname) == "Darwin" ]]; then
        local dir="$HOME/Library/Application Support/go/telemetry"
    else
        local dir="${XDG_CONFIG_HOME:-$HOME/.config}/go/telemetry"
    fi

    if [[ -f $dir/mode ]]; then
        echo "Skip go telemetry because mode file already exists"
    else
        echo "Disable go telemetry"
        mkdir -pv "$dir"
        printf 'off\n' > "$dir/mode"
    fi
}

install_tpm() {
    local tpm_dir="$XDG_CONFIG_HOME/tmux/plugins/tpm"

    if [[ -d $tpm_dir ]]; then
        echo "Skip tmux plugin manager installation because it is already installed"
    else
        echo "Install tmux plugin manager"
        git clone https://github.com/tmux-plugins/tpm "$tpm_dir"
    fi
}

link_config_files() {
    if [ -z "$1" ]; then
        echo "No stow package specified."
        exit 1
    fi

    echo "Link config files from '$1'"
    stow --verbose --dotfiles --no-folding --restow --target="$HOME" --ignore='.gitkeep' --dir="$DOTFILES_HOME" "$1"
}

setup_local_config() {
    mkdir -pv "$DOTFILES_HOME/stow-local/dot-config/git/"
    touch "$DOTFILES_HOME/stow-local/dot-config/git/config.local"

    mkdir -pv "$DOTFILES_HOME/stow-local/dot-config/zsh/"
    touch "$DOTFILES_HOME/stow-local/dot-config/zsh/dot-zshrc.local"

    mkdir -pv "$DOTFILES_HOME/stow-local/dot-config/tmux/"
    touch "$DOTFILES_HOME/stow-local/dot-config/tmux/tmux.conf.local"

    link_config_files stow-local
}


main() {
    link_config_files stow
    echo

    if [[ $(uname) == "Darwin" ]]; then
        link_config_files stow-osx
        echo
    fi

    setup_local_config
    echo

    if command -v emacs > /dev/null; then
        install_doom_emacs
        echo
    fi

    disable_go_telemetry
    echo

    install_uv
    echo

    install_mise
    echo

    install_vite_plus
    echo

    install_tpm
}

main
