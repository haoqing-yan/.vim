if !has('gui_macvim') | finish | endif
function! s:CloseFile(force) abort
  if &buftype !=# ''
    if winnr('$')>1 || tabpagenr('$')>1
      execute 'quit'.(a:force?'!':'')
    endif
    return
  endif
  if &modified && !a:force
    echohl WarningMsg | echo '尚未保存：用 :w 保存，或 :q! 放弃修改' | echohl None
    return
  endif
  let old=bufnr('%')
  if empty(bufname(old)) && !&modified | return | endif
  let shared=len(win_findbuf(old))>1
  let others=filter(getbufinfo({'buflisted':1}),{_,b->b.bufnr!=old && !empty(b.name) && getbufvar(b.bufnr,'&buftype')==# '' && empty(b.windows) && getbufvar(b.bufnr,'work_tab',-1)==get(t:,'work_id',0)})
  call sort(others,{a,b->b.lastused-a.lastused})
  if empty(others)
    keepalt hide enew
  else
    execute 'keepalt hide buffer '.others[0].bufnr
  endif
  if !shared && bufexists(old) && empty(win_findbuf(old))
    execute 'bdelete'.(a:force?'!':'').' '.old
  endif
endfunction
function! s:Track() abort
  if !exists('t:work_id') | let t:work_id=win_getid() | endif
  if &buftype==# '' | let b:work_tab=t:work_id | endif
endfunction
augroup WorkClose
 autocmd!
 autocmd BufEnter * call <SID>Track()
augroup END
call s:Track()
command! -bang WorkClose call <SID>CloseFile(<bang>0)
cnoreabbrev <expr> q getcmdtype()==# ':' && getcmdline()==# 'q' && getcmdpos()==2 ? 'WorkClose' : 'q'
