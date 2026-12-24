#!/bin/bash
# Install miniconda
source ./conda/installMiniconda.sh
# Boostrap java, consider using nix
# conda install -y -c --no-update-deps daizeng1984 sdkman

# C++, use nix please
conda install -y -c conda-forge cmake
conda install -y -c conda-forge clangdev
# conda install -y -c conda-forge conan
# conan remote add bincrafters https://api.bintray.com/conan/bincrafters/public-conan
# conda install -y -c --no-update-deps daizeng1984 ccls

# ruby, use nix please
# native lib via bundler always requires lib path from conda, not friendly at all
# has to use system ruby
# conda install -y -c conda-forge ruby
# Mamba
source "$DOTFILE_LOCAL_PREFIX/lib/miniconda/etc/profile.d/mamba.sh"

# Now we do minimal setup
# Nodejs
mamba install -y -c conda-forge nvim
mamba install -y -c conda-forge nodejs
mamba install -y -c conda-forge yarn

# Tools
mamba install -y -c conda-forge wget
mamba install -y -c conda-forge curl
mamba install -y -c conda-forge coreutils
mamba install -y -c conda-forge tar
mamba install -y -c conda-forge tree
mamba install -y -c conda-forge sed # organic sed
mamba install -y -c conda-forge findutils
mamba install -y -c conda-forge git
mamba install -y -c conda-forge git-lfs
git lfs install
mamba install -y -c conda-forge zsh
mamba install -y -c conda-forge direnv
mamba install -y -c conda-forge neovim
mamba install -y -c conda-forge tmux # was broken at 3.6 (2026-03), 3.8 works with our config
mamba install -y -c conda-forge vim
# Fix https://github.com/conda-forge/tmux-feedstock/issues/12
mamba install -y -c conda-forge ncurses
# Misc
mamba install -y -c conda-forge fzf
mamba install -y -c conda-forge rsync
mamba install -y -c conda-forge trash-cli
mamba install -y -c conda-forge ripgrep
mamba install -y -c conda-forge the_silver_searcher
mamba install -y -c conda-forge jq
mamba install -y -c conda-forge zoxide
mamba install -y -c conda-forge fd-find
mamba install -y -c conda-forge patool
mamba install -y -c conda-forge ranger-fm # might need mamba install standard-imghdr in python 3.13
mamba install -y -c conda-forge eza
mamba install -y -c conda-forge bat
mamba install -y -c conda-forge dust
mamba install -y -c conda-forge httpie
mamba install -y -c conda-forge htop
mamba install -y -c conda-forge pandoc
# python apps in isolated venvs; PIPX_HOME/PIPX_BIN_DIR are set in bashscript/universal_init.sh
mamba install -y -c conda-forge pipx

# install dtrx
mamba install -y -c conda-forge dtrx
mamba install -y -c conda-forge unzip
mamba install -y -c conda-forge unrar
mamba install -y -c conda-forge p7zip

# which samples/*.def profile and tmux colors this machine loads (asks once, skips if registered)
$HOME/.dotfiles/registerMachine.sh

# Configs
source $HOME/.dotfiles/minimal.sh
