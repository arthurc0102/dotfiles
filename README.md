# Dotfiles

> My config files

## Install

Requires `git` and GNU `stow`.

```sh
curl -fsSL https://raw.githubusercontent.com/arthurc0102/dotfiles/main/scripts/setup.zsh | zsh
```

It clones this repo to `$DOTFILES_HOME` (default `~/.dotfiles`) and runs the setup from there.

Or clone it yourself and run `make setup` (or `scripts/setup.zsh`) from the clone, or link config files to the right place by yourself.

## Setup

### Zsh

After updating an existing checkout, run the following from the repo root to
link the shared `.zshenv` without running the tool installers:

```sh
stow --dotfiles --no-folding --restow --target="$HOME" --ignore='.gitkeep' stow
```

Both shells that start with `ZDOTDIR` set and shells that start without it use
the same environment. If Stow reports a conflict with an existing local
`~/.config/zsh/.zshenv`, review and preserve its contents before relinking.

### Git

Update name and email in [git config](./stow/dot-config/git/config)

If you need to use multi account, update [git config local](./stow-local/dot-config/git/config.local) create by [setup.zsh](./scripts/setup.zsh), see example below.

```conf
[includeIf "gitdir:~/projects/work/"]  # The trailing slash is necessary.
  path = ~/.config/git/config.work
```

Or you can create a new file in [git config local folder](./stow-local/dot-config/git/) like example below.

Example for `~/.dotfiles/stow-local/dot-config/git/config.work`

```conf
[core]
  sshCommand = "ssh -o IdentitiesOnly=yes -i ~/.ssh/work.pub"

[user]
  email = work@example.com
  name = Your Name
```

And run [setup.zsh](./scripts/setup.zsh) again to link the config file to the right place.

To sign commits and tags with an SSH key, add the config below to [git config local](./stow-local/dot-config/git/config.local) (or to a per-account config file).

```conf
[user]
  signingkey = ~/.ssh/git-signing

[gpg]
  format = ssh

[commit]
  gpgsign = true

[tag]
  gpgsign = true
```

### Python

Install with uv

```bash
uv python install <version>
```

### Node

Install with mise

```bash
mise use -g node@lts
```

### Homebrew

Dump brew list to Brewfile

```bash
make brew-dump
```

Install from Brewfile

```bash
make brew-install
```

## Test

- Test startup speed: `/usr/bin/time zsh -i -c exit`
