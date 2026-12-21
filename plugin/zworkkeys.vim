if !has('gui_macvim') | finish | endif
function! s:StopOrSave() abort
  let t=get(g:,'workbench_last_term',0)
  if t>0 && bufexists(t) && term_getstatus(t)=~'running'
    DevStop
  elseif &buftype==''
    emenu File.Save
  endif
endfunction
function! s:Navigate(action) abort
  if a:action ==# 'AIChatFocus'
    AIChatFocus
    return
  endif
  if a:action ==# 'WorkClose'
    WorkClose
    return
  endif
  if &buftype !=# ''
    for id in gettabinfo(tabpagenr())[0].windows
      if getbufvar(winbufnr(id),'&buftype') ==# ''
        call win_gotoid(id)
        break
      endif
    endfor
    if &buftype !=# '' | return | endif
  endif
  if a:action =~# '^[1-9]$'
    execute "normal \<Plug>BufTabLine.Go(".a:action.")"
  else
    execute a:action
  endif
endfunction
function! s:Keys() abort
  macmenu File.Close key=<nop>
  macmenu File.Print key=<nop>
  macmenu Tools.List\ Errors<Tab>:cl key=<nop>
  let actions={'w':'WorkClose','p':'WorkFiles','F':'WorkSearch','l':'AIChatFocus'}
  for n in range(1,9) | let actions[n]=string(n) | endfor
  for [key,action] in items(actions)
    let rhs=':call <SID>Navigate('.string(action).')<CR>'
    execute 'nnoremap <silent> <D-'.key.'> '.rhs
    execute 'inoremap <silent> <D-'.key.'> <Esc>'.rhs
    execute 'xnoremap <silent> <D-'.key.'> <Esc>'.rhs
  endfor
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
