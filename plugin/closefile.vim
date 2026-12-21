if exists('g:loaded_close_file_save')
  finish
endif
let g:loaded_close_file_save = 1

function! s:CloseCurrent() abort
  if &filetype ==# 'nerdtree' || &buftype ==# 'nofile' || &buftype ==# 'prompt' || &buftype ==# 'terminal'
    echo '当前窗口不是普通文件，未关闭。'
    return
  endif
  if empty(expand('%:p'))
    if &modified
      echoerr '当前文件还没有文件名，请先使用 :write 文件名 保存。'
    else
      bdelete
    endif
    return
  endif
  if &modified
    update
  endif
  bdelete
endfunction

command! CloseFile call <SID>CloseCurrent()

" Ctrl-W saves modifications and closes the current file buffer.
" Window navigation remains available through Ctrl-W followed by h/j/k/l.
nnoremap <silent> <C-W> :CloseFile<CR>
inoremap <silent> <C-W> <Esc>:CloseFile<CR>
xnoremap <silent> <C-W> <Esc>:CloseFile<CR>
