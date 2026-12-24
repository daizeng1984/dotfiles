#!/bin/bash
# Install pixi and the global CLI tools listed in pixi/pixi-global.toml (replaces installConda.sh;
# both can live side by side, pixi comes first in PATH, see bashscript/universal_init.sh).
# Safe to re-run: `pixi global sync` installs what's missing and removes what's no longer listed.
#
# Add / remove tools:  pixi global install <pkg>  /  pixi global uninstall <pkg>
# Both edit pixi/pixi-global.toml through the symlink, so commit that file afterwards.
DOTFILES_HOME=${DOTFILES_HOME:-$HOME/.dotfiles}
DOTFILE_LOCAL_PREFIX=${DOTFILE_LOCAL_PREFIX:-$DOTFILES_HOME/.local}
export PIXI_HOME=$DOTFILE_LOCAL_PREFIX/pixi

# pixi itself; PIXI_NO_PATH_UPDATE: don't let the installer append to the tracked .bashrc/.zshrc
if [ ! -x "$PIXI_HOME/bin/pixi" ]; then
    INSTALLER_URL=https://pixi.sh/install.sh
    # fresh ubuntu ships wget but not curl
    if command -v curl >/dev/null; then
        curl -fsSL $INSTALLER_URL | PIXI_HOME=$PIXI_HOME PIXI_NO_PATH_UPDATE=1 bash
    else
        wget -qO- $INSTALLER_URL | PIXI_HOME=$PIXI_HOME PIXI_NO_PATH_UPDATE=1 bash
    fi
else
    $PIXI_HOME/bin/pixi self-update
fi
export PATH=$PIXI_HOME/bin:$PATH

# global manifest lives in the repo, pixi reads it from $PIXI_HOME/manifests
mkdir -p $PIXI_HOME/manifests
ln -sfn $DOTFILES_HOME/pixi/pixi-global.toml $PIXI_HOME/manifests/pixi-global.toml
# without CONDA_* vars: each exposed command bakes the activation it was created in, and an active
# conda env (installPixi.sh is sourced from a shell with conda base on) ends up in every trampoline
env $(env | sed -n 's/^\(CONDA_[A-Za-z0-9_]*\)=.*/-u \1/p') pixi global sync

git lfs install --skip-repo

# node CLIs, with pixi's npm into .local (same NPM_CONFIG_PREFIX as bashscript/universal_init.sh)
NPM_CONFIG_PREFIX=$DOTFILE_LOCAL_PREFIX npm install -g @anthropic-ai/claude-code opencode-ai

# which samples/*.def profile and tmux colors this machine loads (asks once, skips if registered)
$DOTFILES_HOME/registerMachine.sh

# Configs (also installs vim-plug + nvim plugins and tpm + tmux plugins)
source $DOTFILES_HOME/minimal.sh
