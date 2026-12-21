" ============================================================
" gVim workbench configuration
" Based on: https://github.com/haoqing-yan/.vim
" Adapted for Windows/gVim while preserving folder picker, LLM,
" fixed line numbers, and IntelliJ Darcula appearance.
" ============================================================
set nocompatible
language en_US
set langmenu=en_US
let mapleader = ' '
let maplocalleader = ' '
let s:config_root = expand('<sfile>:p:h')
let $PATH .= ';' . expand('$HOME/vimfiles/bin')
execute 'source ' . fnameescape(s:config_root . '/plugin/llm.vim')

" Encoding and editor behavior
set encoding=utf-8
set fileencoding=utf-8
set fileformat=unix
set fileencodings=ucs-bom,utf-8,cp936,gb18030,big5,euc-jp,euc-kr,latin1
set hidden
set backspace=indent,eol,start
set autoindent
set smartindent
set tabstop=4
set shiftwidth=4
set softtabstop=4
set expandtab
set number
set norelativenumber
set cursorline
set signcolumn=yes
set updatetime=300
set scrolloff=6
set sidescrolloff=8
set splitbelow
set splitright
set mouse=a
set ignorecase
set smartcase
set incsearch
set hlsearch
set wildmenu
set showtabline=2
set laststatus=2
set ruler
set list
set listchars=space:·,tab:»·,trail:·,extends:>,precedes:<,nbsp:+
if has('clipboard')
  set clipboard=unnamed
endif

" Persistent undo history
set undofile
set undodir=$HOME/vimfiles/undo
if !isdirectory(&undodir)
  call mkdir(&undodir, 'p')
endif

" ============================================================
" Plugins
" ============================================================
let g:polyglot_disabled = ['sleuth']
call plug#begin('$HOME/vimfiles/plugged')

" File tree and UI
Plug 'preservim/nerdtree'
Plug 'Xuyuanp/nerdtree-git-plugin'
Plug 'tiagofumo/vim-nerdtree-syntax-highlight'
Plug 'ctrlpvim/ctrlp.vim'
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
Plug 'ap/vim-buftabline'
Plug 'godlygeek/tabular'

" Markdown and languages
Plug 'preservim/vim-markdown'
Plug 'sheerun/vim-polyglot'
Plug 'uiiaoo/java-syntax.vim'

" IntelliJ Darcula appearance
Plug 'doums/darcula'

" Git
Plug 'airblade/vim-gitgutter'
Plug 'tpope/vim-fugitive'
Plug 'rbong/vim-flog'

" Editing
Plug 'tpope/vim-commentary'
Plug 'tpope/vim-surround'
Plug 'jiangmiao/auto-pairs'
Plug 'editorconfig/editorconfig-vim'

" Completion and LSP
Plug 'prabirshrestha/vim-lsp'
Plug 'mattn/vim-lsp-settings'
Plug 'prabirshrestha/asyncomplete.vim'
Plug 'prabirshrestha/asyncomplete-lsp.vim'
Plug 'prabirshrestha/asyncomplete-buffer.vim'
Plug 'prabirshrestha/asyncomplete-file.vim'

" Navigation and search
Plug 'easymotion/vim-easymotion'
Plug 'justinmk/vim-sneak'
Plug 'liuchengxu/vista.vim'
Plug 'junegunn/fzf'
Plug 'junegunn/fzf.vim'

" Database workbench
Plug 'tpope/vim-dadbod'
Plug 'kristijanhusak/vim-dadbod-ui'

call plug#end()

" Work around vim-polyglot's <afile> error in its indent detector.
if exists('#polyglot-sleuth#BufEnter')
  autocmd! polyglot-sleuth BufEnter
endif

" ============================================================
" Appearance
" ============================================================
if has('gui_running')
  set termguicolors
  set guioptions-=T
  set lines=45
  set columns=120
  set guifont=Consolas:h12
endif
set background=dark
colorscheme darcula
set fillchars=vert:│
syntax enable
syntax on
filetype plugin indent on

" Full syntax highlighting and IDE-like cursor feedback.
set synmaxcol=0
set cursorcolumn
highlight! link LspReferenceText Search
highlight! link LspReferenceRead Search
highlight! link LspReferenceWrite Search
augroup ide_highlighting
  autocmd!
  autocmd CursorMoved * if !exists('w:highlight_match') |
        \ let w:highlight_match = matchadd('IncSearch', '\%' . line('.') . 'l\%' . col('.') . 'c.') | endif
  autocmd CursorMoved * if exists('w:highlight_match') |
        \ call matchdelete(w:highlight_match) |
        \ let w:highlight_match = matchadd('IncSearch', '\%' . line('.') . 'l\%' . col('.') . 'c.') | endif
augroup END

" Airline and buffer tabs
let g:airline_theme = 'dark'
let g:airline#extensions#tabline#enabled = 1
let g:airline#extensions#branch#enabled = 1
let g:airline#extensions#hunks#enabled = 1
let g:buftabline_numbers = 2
let g:buftabline_indicators = 1

" NERDTree
let g:NERDTreeShowHidden = 1
let g:NERDTreeQuitOnOpen = 0
let g:NERDTreeMinimalUI = 1
let g:NERDTreeWinSize = 32
let g:NERDTreeWinPos = 'left'
let g:NERDTreeDirArrowExpandable = '>'
let g:NERDTreeDirArrowCollapsible = 'v'
let g:NERDTreeAutoDeleteBuffer = 1

" CtrlP
let g:ctrlp_map = '<C-p>'
let g:ctrlp_cmd = 'CtrlP'
let g:ctrlp_working_path_mode = 'ra'

" GitGutter
let g:gitgutter_enabled = 1
let g:gitgutter_map_keys = 0
let g:gitgutter_sign_added = '+'
let g:gitgutter_sign_modified = '~'
let g:gitgutter_sign_removed = '-'
let g:gitgutter_sign_removed_first_line = '^'
let g:gitgutter_sign_modified_removed = '-'
hi! link GitGutterAdd GitAddStripe
hi! link GitGutterChange GitChangeStripe
hi! link GitGutterDelete GitDeleteStripe
nmap <leader>hp <Plug>(GitGutterPreviewHunk)
nmap <leader>hs <Plug>(GitGutterStageHunk)
nmap <leader>hu <Plug>(GitGutterUndoHunk)

" Markdown
let g:mkdp_auto_start = 0
let g:vim_markdown_folding_disabled = 0
let g:vim_markdown_toc_autofit = 1
let g:vim_markdown_conceal = 0

" Vista
let g:vista_default_executive = 'vim_lsp'
let g:vista_sidebar_width = 32

" fzf
let $FZF_DEFAULT_COMMAND = 'rg --files --hidden --glob "!.git/*"'
let g:fzf_layout = { 'window': { 'width': 0.95, 'height': 0.85 } }
let g:fzf_preview_window = ['right:50%', 'ctrl-/']

" Completion
set completeopt=menuone,noinsert,noselect
let g:asyncomplete_auto_popup = 1
let g:asyncomplete_auto_completeopt = 0

" LSP
let g:lsp_diagnostics_enabled = 1
let g:lsp_diagnostics_echo_cursor = 1
let g:lsp_document_code_action_signs_enabled = 1
let g:lsp_settings_filetype_java = ['eclipse-jdt-ls']

" Language-specific settings
let g:java_ignore_markdown = 1
let g:java_highlight_all = 1
let g:EasyMotion_do_mapping = 0
let g:sneak#label = 1

" ============================================================
" Recent Files
" ============================================================
let s:recent_file = expand('$HOME/vimfiles/recent-files.json')
let g:recent_files = []

function! g:LoadRecentFiles() abort
  if filereadable(s:recent_file)
    try
      let g:recent_files = json_decode(join(readfile(s:recent_file), "\n"))
    catch
      let g:recent_files = []
    endtry
  endif
  if type(g:recent_files) != v:t_list
    let g:recent_files = []
  endif
endfunction

function! g:SaveRecentFiles() abort
  if !isdirectory(fnamemodify(s:recent_file, ':h'))
    call mkdir(fnamemodify(s:recent_file, ':h'), 'p')
  endif
  call writefile([json_encode(g:recent_files)], s:recent_file)
endfunction

function! g:RecentOpen(index) abort
  if a:index < 0 || a:index >= len(g:recent_files)
    return
  endif
  let l:file = g:recent_files[a:index]
  if filereadable(l:file)
    execute 'edit ' . fnameescape(l:file)
  else
    echohl WarningMsg
    echom 'Recent file no longer exists: ' . l:file
    echohl None
  endif
endfunction

function! g:RefreshRecentFilesMenu() abort
  if !has('gui_running')
    return
  endif
  menu <silent> File.Recent\ Files :RecentFiles<CR>
endfunction

function! g:AddRecentFile() abort
  let l:file = expand('<afile>:p')
  if empty(l:file) || !filereadable(l:file) || &buftype !=# ''
    return
  endif
  call filter(g:recent_files, 'v:val !=# l:file')
  call insert(g:recent_files, l:file)
  if len(g:recent_files) > 20
    call remove(g:recent_files, 20, -1)
  endif
  call g:SaveRecentFiles()
  call g:RefreshRecentFilesMenu()
endfunction

command! RecentFiles call g:ShowRecentFiles()

function! g:ShowRecentFiles() abort
  call g:LoadRecentFiles()
  if empty(g:recent_files)
    echom 'No recent files.'
    return
  endif
  let l:items = []
  let l:index = 0
  for l:file in g:recent_files
    call add(l:items, printf('%2d  %s', l:index + 1, l:file))
    let l:index += 1
  endfor
  call add(l:items, '')
  call add(l:items, 'Enter a number to open, or press Enter to cancel:')
  let l:choice = input(l:items)
  if empty(l:choice)
    return
  endif
  call g:RecentOpen(str2nr(l:choice) - 1)
endfunction

call g:LoadRecentFiles()
call g:RefreshRecentFilesMenu()
augroup recent_files
  autocmd!
  autocmd BufReadPost,BufNewFile * call g:AddRecentFile()
augroup END

" ============================================================
" Open Folder - native Windows picker
" ============================================================
function! g:OpenFolderDialog() abort
  if !has('win32')
    echohl ErrorMsg
    echom 'The folder picker is currently configured for Windows only.'
    echohl None
    return
  endif
  let script = s:config_root . '/open_folder.ps1'
  let command = 'powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ' . shellescape(script) . ' ' . shellescape(getcwd())
  let selected = systemlist(command)
  if v:shell_error != 0 || empty(selected)
    return
  endif
  let folder = selected[0]
  let folder = substitute(folder, '\r', '', 'g')
  let folder = substitute(folder, '^"\|"$', '', 'g')
  if empty(folder)
    return
  endif
  let folder = fnamemodify(folder, ':p')
  if !isdirectory(folder)
    echohl ErrorMsg
    echom 'Folder does not exist: ' . folder
    echohl None
    return
  endif
  if winnr('$') > 1 || !empty(bufname('%')) || &modified || &buftype !=# ''
    tabnew
  endif
  execute 'tcd ' . fnameescape(folder)
  execute 'NERDTree ' . fnameescape(folder)
endfunction
command! -nargs=? -complete=dir OpenFolder call g:OpenFolderDialog()
if has('gui_running')
  menu <silent> File.Open\ Folder :OpenFolder<CR>
endif

" ============================================================
" Generic OpenAI-compatible LLM
" Configuration: C:\Users\Lenovo\vimfiles\llm-config.json
" The integration itself is loaded from this repository's plugin/llm.vim.
" ============================================================

" ============================================================
" Filetype settings
" ============================================================
augroup filetype_settings
  autocmd!
  autocmd BufNewFile,BufRead *.define setf define
  autocmd FileType go setlocal tabstop=4 noexpandtab
  autocmd FileType c,cpp setlocal shiftwidth=4 expandtab
  autocmd FileType lua setlocal shiftwidth=4
  autocmd FileType sh setlocal shiftwidth=2 expandtab
  autocmd FileType python setlocal tabstop=4 shiftwidth=4 expandtab autoindent
  autocmd FileType ruby,javascript,html,css,xml setlocal tabstop=2 shiftwidth=2 softtabstop=2 expandtab autoindent
augroup END

" ============================================================
" Key mappings
" ============================================================
" File tree and workbench
nnoremap <silent> <C-n> :NERDTreeToggle<CR>
nnoremap <silent> <C-p> :CtrlP<CR>
nnoremap <silent> <leader>e :NERDTreeFind<CR>
nnoremap <silent> <leader>fo :OpenFolder<CR>
nnoremap <silent> <leader>fr :RecentFiles<CR>
nnoremap <silent> <leader>tw :vertical resize 40<CR>
nnoremap <silent> <leader>o :Vista!!<CR>
if executable('fzf')
  nnoremap <silent> <leader>ff :Files<CR>
  nnoremap <silent> <leader>fb :Buffers<CR>
else
  nnoremap <silent> <leader>ff :CtrlP<CR>
  nnoremap <silent> <leader>fb :CtrlPBuffer<CR>
endif
nnoremap <silent> <leader>fg :Rg<Space>
nnoremap <silent> <leader>/ :Rg<Space>
nnoremap <silent> <leader>fw :call VimConfigRg(expand('<cword>'), 0)<CR>
nnoremap <silent> <leader>ts :set list!<CR>
nnoremap <silent> <leader>bn :call VimConfigBufferAction('next')<CR>
nnoremap <silent> <leader>bp :call VimConfigBufferAction('previous')<CR>
nnoremap <silent> <leader>bd :call VimConfigBufferAction('delete')<CR>
nnoremap <silent> <leader>mp :call VimConfigMarkdownPreview()<CR>
nnoremap <silent> <leader>mt :Toc<CR>

" Fast movement
nnoremap H 0
nnoremap J 5j
nnoremap K 5k
nnoremap L $

" Completion
inoremap <expr> <Tab> pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<C-h>"
inoremap <expr> <CR> pumvisible() ? "\<C-y>" : "\<CR>"
imap <C-Space> <Plug>(asyncomplete_force_refresh)
imap <C-@> <Plug>(asyncomplete_force_refresh)

" LSP and definition navigation
function! VimConfigGoToDefinition() abort
  for l:server in lsp#get_allowed_servers()
    if lsp#get_server_status(l:server) ==# 'running'
      call LspDefinition()
      return
    endif
  endfor
  let l:symbol = expand('<cword>')
  if !empty(l:symbol) && !empty(taglist(l:symbol))
    execute 'tag ' . l:symbol
    return
  endif
  let l:file = expand('<cfile>')
  if !empty(l:file) && (filereadable(l:file) || isdirectory(l:file))
    execute 'edit ' . fnameescape(l:file)
    return
  endif
  echohl WarningMsg
  echom 'No language server is running for this file. For Java run :LspInstallServer eclipse-jdt-ls'
  echohl None
endfunction

nnoremap <silent> gd :call VimConfigGoToDefinition()<CR>
nnoremap <silent> <C-LeftMouse> :call VimConfigGoToDefinition()<CR>
inoremap <silent> <C-LeftMouse> <C-o>:call VimConfigGoToDefinition()<CR>
nnoremap <silent> gD :LspDeclaration<CR>
nnoremap <silent> gi :LspImplementation<CR>
nnoremap <silent> gr :LspReferences<CR>
nnoremap <silent> gy :LspTypeDefinition<CR>
nnoremap <silent> <leader>lh :LspHover<CR>
nnoremap <silent> <leader>lr :LspRename<CR>
nnoremap <silent> <leader>lf :LspDocumentFormat<CR>
nnoremap <silent> <leader>ld :LspDocumentDiagnostics<CR>
nnoremap <silent> [d :LspPreviousDiagnostic<CR>
nnoremap <silent> ]d :LspNextDiagnostic<CR>

" EasyMotion and Sneak
nmap <leader><leader>w <Plug>(easymotion-overwin-w)
nmap <leader><leader>f <Plug>(easymotion-overwin-f)
nmap <leader><leader>j <Plug>(easymotion-j)
nmap <leader><leader>k <Plug>(easymotion-k)
nmap s <Plug>Sneak_s
nmap S <Plug>Sneak_S
xmap s <Plug>Sneak_s
xmap S <Plug>Sneak_S
omap s <Plug>Sneak_s
omap S <Plug>Sneak_S

" Git
nnoremap <silent> <leader>gs :Git<CR>
nnoremap <silent> <leader>gc :Git commit<CR>
nnoremap <silent> <leader>gl :Flog<CR>
nnoremap <silent> <leader>gh :Gclog -- %<CR>:copen<CR>
nnoremap <silent> <leader>gb :Git blame<CR>
nnoremap <silent> <leader>gd :Gvdiffsplit<CR>
nnoremap <silent> <leader>gp :Git push<CR>
nnoremap <silent> <leader>gf :Git fetch<CR>

" LLM
nnoremap <silent> <leader>ai :LLMChat<CR>
nnoremap <silent> <leader>ae :LLMExplain<CR>
vnoremap <silent> <leader>ae :LLMExplainSelection<CR>

" Database UI
nnoremap <silent> <leader>db :DBUIToggle<CR>

" Split navigation
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

" ============================================================
" Helper functions
" ============================================================
augroup completion_settings
  autocmd!
  autocmd User asyncomplete_setup call asyncomplete#register_source(asyncomplete#sources#buffer#get_source_options({
        \ 'name': 'buffer',
        \ 'allowlist': ['*'],
        \ 'completor': function('asyncomplete#sources#buffer#completor'),
        \ }))
  autocmd User asyncomplete_setup call asyncomplete#register_source(asyncomplete#sources#file#get_source_options({
        \ 'name': 'file',
        \ 'allowlist': ['*'],
        \ 'completor': function('asyncomplete#sources#file#completor'),
        \ }))
augroup END

command! -bang -nargs=* Rg call VimConfigRg(<q-args>, <bang>0)

function! VimConfigRg(query, fullscreen) abort
  let l:query = a:query
  if empty(l:query)
    let l:query = input('Rg> ')
  endif
  if empty(l:query)
    return
  endif
  if !executable('fzf')
    if !executable('rg')
      echohl ErrorMsg
      echom 'Project search requires ripgrep (rg) or fzf.'
      echohl None
      return
    endif
    let l:command = 'rg --column --line-number --no-heading --color=never --smart-case --hidden --glob "!.git/*" -- ' . shellescape(l:query)
    let l:old_efm = &l:errorformat
    try
      setlocal errorformat=%f:%l:%c:%m
      cexpr system(l:command)
    finally
      let &l:errorformat = l:old_efm
    endtry
    copen
    return
  endif
  let l:command = 'rg --column --line-number --no-heading --color=always --smart-case --hidden --glob "!.git/*" -- ' . shellescape(l:query)
  try
    call fzf#vim#grep(l:command, 1, fzf#vim#with_preview(), a:fullscreen)
  catch
    echohl ErrorMsg
    echom 'Project search failed: ' . v:exception
    echohl None
  endtry
endfunction

function! VimConfigBufferAction(action) abort
  if &filetype ==# 'nerdtree'
    wincmd p
  endif
  if a:action ==# 'next'
    bnext
  elseif a:action ==# 'previous'
    bprevious
  elseif a:action ==# 'delete'
    bdelete
  endif
endfunction

" Markdown preview using Glow when installed.
function! s:MarkdownPreviewWindow(source) abort
  for l:window in range(1, winnr('$'))
    let l:buffer = winbufnr(l:window)
    if getbufvar(l:buffer, 'vim_config_markdown_preview_source', '') ==# a:source
      return l:window
    endif
  endfor
  return 0
endfunction

function! VimConfigMarkdownPreview(...) abort
  if &filetype !=# 'markdown'
    echohl WarningMsg
    echom 'Markdown preview is only available in Markdown files.'
    echohl None
    return
  endif
  if !executable('glow')
    echohl WarningMsg
    echom 'Glow is not installed. Install it with: winget install charmbracelet.glow'
    echohl None
    return
  endif
  let l:source = expand('%:p')
  if empty(l:source)
    return
  endif
  let l:preview_window = s:MarkdownPreviewWindow(l:source)
  if l:preview_window > 0
    execute l:preview_window . 'wincmd w'
    return
  endif
  let l:source_window = winnr()
  botright vertical new
  vertical resize 60
  execute 'terminal ++curwin glow --style dark --pager ' . fnameescape(l:source)
  let b:vim_config_markdown_preview_source = l:source
  setlocal nonumber norelativenumber signcolumn=no nolist winfixwidth
  execute l:source_window . 'wincmd w'
endfunction

function! VimConfigRefreshMarkdownPreview() abort
  if &filetype !=# 'markdown' || !executable('glow')
    return
  endif
  let l:source = expand('%:p')
  let l:preview_window = s:MarkdownPreviewWindow(l:source)
  if l:preview_window == 0
    call VimConfigMarkdownPreview()
    return
  endif
  let l:source_window = winnr()
  execute l:preview_window . 'wincmd w'
  silent! bwipeout!
  execute 'terminal ++curwin glow --style dark --pager ' . fnameescape(l:source)
  let b:vim_config_markdown_preview_source = l:source
  setlocal nonumber norelativenumber signcolumn=no nolist winfixwidth
  execute l:source_window . 'wincmd w'
endfunction

function! VimConfigCloseMarkdownPreviews() abort
  let l:source_window = win_getid()
  for l:window in reverse(range(1, winnr('$')))
    let l:buffer = winbufnr(l:window)
    if !empty(getbufvar(l:buffer, 'vim_config_markdown_preview_source', ''))
      execute l:window . 'wincmd w'
      close
    endif
  endfor
  call win_gotoid(l:source_window)
endfunction

augroup workbench_settings
  autocmd!
  autocmd StdinReadPre * let s:std_in=1
  autocmd VimEnter * call VimConfigOpenWorkbenchLayout()
  if !has('nvim')
    autocmd FileType markdown call VimConfigMarkdownPreview()
    autocmd BufWritePost *.md call VimConfigRefreshMarkdownPreview()
    autocmd BufEnter * if &filetype !=# 'markdown' && empty(get(b:, 'vim_config_markdown_preview_source', '')) | call VimConfigCloseMarkdownPreviews() | endif
  endif
augroup END

function! VimConfigOpenWorkbenchLayout() abort
  if exists('s:std_in') || !exists(':NERDTree')
    return
  endif
  if argc() == 0
    return
  endif
  if argc() == 1 && isdirectory(argv()[0])
    let l:root = fnamemodify(argv()[0], ':p')
    execute 'cd ' . fnameescape(l:root)
    enew
    execute 'NERDTreeToggle ' . fnameescape(l:root)
    wincmd p
    return
  endif
  if argc() == 1 && filereadable(argv()[0])
    let l:file = fnamemodify(argv()[0], ':p')
    execute 'cd ' . fnameescape(fnamemodify(l:file, ':h'))
    silent! NERDTreeFind
    wincmd p
    return
  endif
  execute 'NERDTreeToggle ' . fnameescape(getcwd())
  wincmd p
endfunction
