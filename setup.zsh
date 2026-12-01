#!/bin/zsh

set -e

source $(dirname $0)/stow/dot-zshenv  # Load variables, like DOTFILES_HOME and XDG etc.

check() {
    command -v git > /dev/null || { echo "Git not installed."; exit 1; }
    command -v stow > /dev/null || { echo "GNU Stow not installed."; exit 1; }
}

install_dotfiles() {
    if [[ -d $DOTFILES_HOME ]]; then
        echo "Dotfiles already installed"
        return
    fi

    echo "Install dotfiles"
    git clone https://github.com/arthurc0102/dotfiles.git "$DOTFILES_HOME"
}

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
        $XDG_CONFIG_HOME/emacs/bin/doom install
        $XDG_CONFIG_HOME/emacs/bin/doom sync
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
    check

    install_dotfiles
    echo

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
