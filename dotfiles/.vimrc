" ~/.vimrc — seeded by devpod template

syntax on
set number
set relativenumber
set tabstop=4
set shiftwidth=4
set expandtab
set smartindent
set hlsearch
set incsearch
set ignorecase
set smartcase
set nowrap
set scrolloff=8
set colorcolumn=100
set backspace=indent,eol,start
set ruler
set showcmd
set wildmenu
set laststatus=2

" Keep undo history across sessions
if has('persistent_undo')
    set undofile
    set undodir=~/.vim/undodir
    silent! call mkdir(expand('~/.vim/undodir'), 'p')
endif
