# dotfiles

This is a public configuration repository. Session journals and personal
context belong in private Trilium; see [AGENTS.md](AGENTS.md).

After cloning, enable the commit guard:

```sh
git config core.hooksPath .githooks
```

### Setup

1. Ensure that `zsh` is installed. Don't worry about setting it as your shell, ohmyzsh will do that.
2. Install ohmyzsh: https://ohmyz.sh/#install

Machine setup runbooks:

- [Inspect Linux updates and summarize advisories](docs/update-brief.md)
- [Fedora GNOME alongside KDE](docs/fedora-gnome.md)
- [Chewy desktop setup and Niri experiment](hosts/chewy/README.md)
- [Viper GNOME rollout checklist](hosts/viper/gnome.md)

- [Voxtype push-to-talk dictation](docs/voxtype-push-to-talk-runbook.md)
- [Clipboard copying from Lucifer through Mosh and tmux](docs/mosh-tmux-clipboard.md)
- [viper system config (host-specific: SSSD offline login, hang diagnostics)](hosts/viper/README.md)
- [Programming fonts: installation, trials, features, and rollback](docs/programming-fonts.md)

### Neovim

The Neovim config is intentionally small and project-scoped. Link it into the
standard config location:

```sh
mkdir -p ~/.config
ln -s ~/code/dotfiles/nvim ~/.config/nvim
```

See [`nvim/README.md`](nvim/README.md) for the usage guide and
[`nvim/DEVELOPING.md`](nvim/DEVELOPING.md) for maintenance and extension.

Clone this locally and ensure the `~/.zshrc` contains something like this:

```
# Path to your oh-my-zsh installation.
ZSH="/home/michael/.oh-my-zsh"
ZSH_CUSTOM=$HOME/code/dotfiles/zsh

source $ZSH/oh-my-zsh.sh
```


### Emacs

I do not miss using Emacs at all.

Prerequesites:

    export CODE_PATH="$(pwd)/emacs"
    mkdir -p ~/.emacs.d/
    cd ~/.emacs.d/
    ln -s $CODE_PATH/init.el
    ln -s $CODE_PATH/Cask

    brew install cask

    cask
