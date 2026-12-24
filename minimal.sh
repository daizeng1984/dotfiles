# vim/neovim
source $HOME/.dotfiles/neovim/configNeovim.sh

# tmux
source $HOME/.dotfiles/tmux/configTmux.sh

# fzf
[ -d ~/.fzf ] || git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
# TODO: fzf recipe is not complete
mkdir -p $HOME/.dotfiles/.local/lib/miniconda/share/fzf/plugin
# -O overwrites on re-runs (-P would add fzf.vim.1, .2, ...)
wget -q -O $HOME/.dotfiles/.local/lib/miniconda/share/fzf/plugin/fzf.vim https://raw.githubusercontent.com/junegunn/fzf/master/plugin/fzf.vim

# gnupg (use x11 pinentry for https://github.com/jamessan/vim-gnupg/issues/32)
mkdir -p ~/.gnupg && chmod 700 ~/.gnupg
# only add what's missing, so re-runs don't pile up lines; the x11 pinentry only where it exists
# (Fedora ships pinentry-qt/curses, the default /usr/bin/pinentry picks one of them)
_gpg_lines="max-cache-ttl 34560000
default-cache-ttl 34560000"
[ -x /bin/pinentry-x11 ] && _gpg_lines="$_gpg_lines
pinentry-program /bin/pinentry-x11"
printf '%s\n' "$_gpg_lines" | while IFS= read -r _line; do
    grep -qxF "$_line" ~/.gnupg/gpg-agent.conf 2>/dev/null || printf '%s\n' "$_line" >> ~/.gnupg/gpg-agent.conf
done
unset _gpg_lines _line
gpgconf --kill gpg-agent # which automatically restart in wsl
# gpg-agent --daemon
