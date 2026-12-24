# tpm: clone once, update on re-runs, then install the plugins listed in .tmux.conf. bin/install_plugins
# works without a running tmux and from inside one (unlike `tmux new-session`, which can't nest)
if [ -d $HOME/.tmux/plugins/tpm/.git ]; then
    git -C $HOME/.tmux/plugins/tpm pull -q
else
    rm -rf $HOME/.tmux/plugins/tpm
    git clone https://github.com/tmux-plugins/tpm $HOME/.tmux/plugins/tpm
fi
$HOME/.tmux/plugins/tpm/bin/install_plugins
