if has('nvim') | finish | endif
let g:NERDTreeGitStatusHighlightingCustom=extend(get(g:,'NERDTreeGitStatusHighlightingCustom',{}),{'Renamed':'ctermfg=110 guifg=#86bddd','Clean':'ctermfg=108 guifg=#95ba96'},'keep')
function! s:Folder(path) abort
  let dir=empty(a:path) ? browsedir('打开文件夹',getcwd()) : a:path
  if empty(dir) | return | endif
  if !isdirectory(dir) | echoerr '目录不存在' | return | endif
  let dir=fnamemodify(dir,':p')
  if winnr('$')>1 || !empty(bufname('%')) || &modified || &buftype!='' | tabnew | endif
  execute 'tcd '.fnameescape(dir)
  let g:NERDTreeWinPos = 'left'
  execute 'NERDTree '.fnameescape(dir)
  wincmd H
endfunction
command! -nargs=? -complete=dir OpenFolder call <SID>Folder(<q-args>)
nnoremap <silent> <leader>fo :OpenFolder<CR>
function! s:Menu() abort
  anoremenu 10.315 File.打开文件夹… :OpenFolder<CR>
endfunction
augroup FolderPicker
 autocmd!
 autocmd GUIEnter * call <SID>Menu()
augroup END
