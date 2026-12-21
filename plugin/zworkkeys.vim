if !has('gui_macvim') | finish | endif
function! s:StopOrSave() abort
  let t=get(g:,'workbench_last_term',0)
  if t>0 && bufexists(t) && term_getstatus(t)=~'running'
    DevStop
  elseif &buftype==''
    emenu File.Save
  endif
endfunction
function! s:Keys() abort
  macmenu File.Save key=<nop>
  nnoremap <silent> <D-r> :DevRun<CR>
  inoremap <silent> <D-r> <Esc>:DevRun<CR>
  xnoremap <silent> <D-r> <Esc>:DevRun<CR>
  nnoremap <silent> <D-s> :call <SID>StopOrSave()<CR>
  inoremap <silent> <D-s> <C-O>:call <SID>StopOrSave()<CR>
  xnoremap <silent> <D-s> <Esc>:call <SID>StopOrSave()<CR>
  tnoremap <silent> <D-s> <C-W>:DevStop<CR>
endfunction
augroup WorkKeys
  autocmd!
  autocmd GUIEnter * call <SID>Keys()
augroup END
if has('gui_running') && v:vim_did_enter | call s:Keys() | endif
