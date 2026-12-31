" Python provider (UltiSnips, coc-snippets): pixi's global python env, which has pynvim. Not a PATH
" search: in a pixi project dir (or nvim started from a pixi tool like ranger) python3 is that env's,
" without pynvim, and conda base's python no longer backs it up
let s:pixi_python = (empty($PIXI_HOME) ? expand('~/.dotfiles/.local/pixi') : $PIXI_HOME) . '/envs/python/bin/python3'
if has('nvim') && executable(s:pixi_python)
    let g:python3_host_prog = s:pixi_python
endif

" They said this is not necessary in neovim
set backspace=indent,eol,start
set nocp
set ww=b,s,<,>,[,]
set hlsearch
set ignorecase
set smartcase
set number
set ruler		" show the cursor position all the time
set cursorline
"Set tab == 4spaces
set expandtab
set tabstop=4
set shiftwidth=4
set smarttab
set autoindent
set smartindent
set so=5 " scroll lines above/below cursor
set sidescrolloff=5
set lazyredraw
set magic " for regular expressions
set autoread
" set pastetoggle=<F3>
set conceallevel=1
" clipboard will be set as OSC52 (nvim only: vim has no :lua / vim.ui.clipboard)
" set clipboard=unnamedplus
if has('nvim')
lua <<EOF
-- Force OSC 52 as the clipboard
vim.g.clipboard = {
    name = 'OSC52',
    copy = {
        ['+'] = require('vim.ui.clipboard.osc52').copy('+'),
        ['*'] = require('vim.ui.clipboard.osc52').copy('*'),
    },
    paste = {
        -- Alacritty paste can sometimes be finicky via OSC 52; 
        -- this fallback uses the internal register if the terminal blocks the read
        ['+'] = require('vim.ui.clipboard.osc52').paste('+'),
        ['*'] = require('vim.ui.clipboard.osc52').paste('*'),
    },
}
-- Do NOT sync normal y/d/etc to the system clipboard; keep them in vim's own
-- registers. Use <C-c> (see keys.vimrc) to explicitly copy to the "+ register.
vim.opt.clipboard = ''
EOF
endif

" set completeopt=longest,menuone,preview
filetype plugin indent on
set omnifunc=syntaxcomplete#Complete

" Add rtp. Keep nvim's own <prefix>/lib/nvim from the default rtp: it holds the bundled treesitter
" parsers (markdown, lua, vim...), which the runtime ftplugins start since nvim 0.12
let s:nvim_lib = filter(split(&runtimepath, ','), 'v:val =~# "/lib/nvim$"')
set runtimepath=$XDG_CONFIG_HOME/nvim/runtime
set runtimepath+=$HOME/.local/share/nvim/site
set runtimepath+=$VIMRUNTIME
for s:dir in s:nvim_lib
    let &runtimepath .= ',' . s:dir
endfor

"Set textwidth to avoid auto wrapping (insert new line)
set textwidth=0
"set shell=/bin/bash

"Fix ctrl-q
silent !stty -ixon > /dev/null 2>/dev/null

"Display key command
set showcmd

"Make sure switch buffer wont clear undo
set hidden

" Syntax on always
syntax on
syntax enable

" Backup and undo https://www.gregjs.com/vim/2016/do-yourself-a-favor-and-modularize-your-vimrc-init-vim/
set backupdir=$HOME/.config/nvim/backup
set directory=$HOME/.config/nvim/backup
if has("vms")
  set nobackup		" do not keep a backup file, use versions instead
else
  set backup
endif
set undodir=$HOME/.config/nvim/undodir
" vim and nvim undo files are incompatible (E824 when vim opens a file nvim edited): give vim its own
if !has('nvim')
    set undodir=$HOME/.config/nvim/undodir-vim
    call mkdir(&undodir, 'p')
endif
set undofile
set undolevels=100
set undoreload=1000

" I don't like mouse in VIM
if has('mouse')
  set mouse=
endif


" Session: Ignore keymapping etc when saving or load session
set ssop-=options " do not store global and local values in a session 
set ssop-=folds " do not store folds


"Fold for syntax ( { [
set foldmethod=syntax
set foldlevel=100

set nrformats-=octal

set ttimeout
set ttimeoutlen=100


" Check filetype and apply plugin
filetype plugin on
" Unix as standard file type
set ffs=unix,dos,mac
" set encoding=utf-8
set fileencoding=utf-8

"GLSL syntax
au BufNewFile,BufRead *.frag,*.vert,*.fp,*.vp,*.glsl,*.frag.glsl,*.vert.glsl set filetype=glsl 
"Scala
au BufNewFile,BufRead *.sc,*.scala set filetype=scala 
" Javascript
au BufNewFile,BufRead *.js set filetype=javascript 
" detect .md as markdown instead of modula-2
autocmd BufNewFile,BufReadPost *.md set filetype=markdown
" stop highlighting of underscores in markdown files
autocmd BufNewFile,BufRead,BufEnter *.md,*.markdown :syntax match markdownIgnore "_"

" stop saving the crap due to typo
autocmd BufWritePre [\:\;\'\[\]\,\?\1\!\.\"] throw 'Forbidden file name: ' . expand('<afile>')


" TODO?
if &listchars ==# 'eol:$'
  set listchars=tab:>\ ,trail:-,extends:>,precedes:<,nbsp:+
endif

if has('path_extra')
  setglobal tags-=./tags tags^=./tags;
endif

" https://github.com/lewis6991/impatient.nvim#notice
if has('nvim')
    " vim.loader.enable()
endif

set lazyredraw
set ttyfast
