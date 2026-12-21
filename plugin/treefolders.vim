" Native folder signs: preserve NERDTree's indentation, click targets and names.
if !has('gui_win32') || !has('xpm_w32') || !exists('*sign_placelist')
  finish
endif
let s:icons = expand('<sfile>:p:h:h') . '/icons/'
for s:state in ['Open', 'Closed']
  let s:file = s:icons . 'folder-' . tolower(s:state) . '.xpm'
  if !filereadable(s:file) | finish | endif
  call sign_define('WorkbenchFolder' . s:state, {'icon': s:file})
endfor

function! s:Paint(buf, timer) abort
  if !bufloaded(a:buf) || getbufvar(a:buf, '&filetype') !=# 'nerdtree' | return | endif
  call setbufvar(a:buf, 'folder_timer', -1)
  let signs = []
  let n = 0
  let opened = g:NERDTreeDirArrowCollapsible . ' '
  let closed = g:NERDTreeDirArrowExpandable . ' '
  for row in getbufline(a:buf, 1, '$')
    let n += 1
    let node = trim(row)
    if stridx(node, opened) == 0
      let kind = 'Open'
    elseif stridx(node, closed) == 0
      let kind = 'Closed'
    elseif n == 1 && node =~# '/$'
      let kind = 'Open'
    else
      continue
    endif
    call add(signs, {'buffer': a:buf, 'group': 'WorkbenchFolders', 'name': 'WorkbenchFolder' . kind,
          \ 'lnum': n, 'priority': 5})
  endfor
  call sign_unplace('WorkbenchFolders', {'buffer': a:buf})
  if !empty(signs) | call sign_placelist(signs) | endif
endfunction

function! s:Changed(buf, ...) abort
  if getbufvar(a:buf, 'folder_timer', -1) < 0
    call setbufvar(a:buf, 'folder_timer', timer_start(20, function('s:Paint', [a:buf])))
  endif
endfunction

function! s:Attach(buf) abort
  if getbufvar(a:buf, '&filetype') !=# 'nerdtree' | return | endif
  if !getbufvar(a:buf, 'folder_listener', 0)
    call setbufvar(a:buf, 'folder_listener', listener_add(function('s:Changed'), a:buf))
  endif
  call s:Changed(a:buf)
endfunction

augroup workbench_folder_icons
  autocmd!
  autocmd FileType nerdtree call <SID>Attach(bufnr('%'))
  autocmd BufWinEnter NERD_tree_* call <SID>Attach(bufnr('%'))
augroup END
for s:tree in getbufinfo({'bufloaded': 1})
  if getbufvar(s:tree.bufnr, '&filetype') ==# 'nerdtree'
    call s:Attach(s:tree.bufnr)
  endif
endfor
