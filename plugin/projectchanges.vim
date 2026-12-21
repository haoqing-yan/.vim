if exists('g:loaded_project_changes_panel')
  finish
endif
let g:loaded_project_changes_panel = 1

function! s:Root() abort
  if exists('t:project_changes_root') && isdirectory(t:project_changes_root)
    return t:project_changes_root
  endif
  let l:dir = expand('%:p:h')
  while !empty(l:dir) && l:dir !=# fnamemodify(l:dir, ':h')
    if isdirectory(l:dir . '/.git') || filereadable(l:dir . '/.git')
      return l:dir
    endif
    let l:dir = fnamemodify(l:dir, ':h')
  endwhile
  return getcwd()
endfunction

function! s:Refresh() abort
  if !exists('t:project_changes_buf') || !bufexists(t:project_changes_buf)
    return
  endif
  let l:root = s:Root()
  let l:lines = ['Project changes', '  A  新增    M  修改    R/C  重命名或复制', '']
  let l:result = systemlist('git -C ' . shellescape(l:root) . ' status --short --untracked-files=all')
  if v:shell_error != 0
    call add(l:lines, 'Git 仓库不可用: ' . l:root)
  else
    for l:item in l:result
      if len(l:item) < 3 | continue | endif
      let l:status = strpart(l:item, 0, 2)
      if stridx(l:status, 'D') >= 0
        continue
      endif
      let l:path = substitute(strpart(l:item, 3), '"', '', 'g')
      if empty(l:path) | continue | endif
      let l:kind = stridx(l:status, '?') >= 0 ? 'A' : (stridx(l:status, 'R') >= 0 ? 'R' : (stridx(l:status, 'C') >= 0 ? 'C' : 'M'))
      call add(l:lines, printf('[%s] %s', l:kind, l:path))
    endfor
  endif
  if len(l:lines) == 3
    call add(l:lines, '没有新增或修改的文件')
  endif
  let l:lines = map(l:lines, 'substitute(v:val, "\\r", "", "g")')
  call win_execute(bufwinid(t:project_changes_buf), 'setlocal modifiable')
  call setbufline(t:project_changes_buf, 1, l:lines)
  if line('$', bufwinid(t:project_changes_buf)) > len(l:lines)
    call deletebufline(t:project_changes_buf, len(l:lines) + 1, '$')
  endif
  call setbufvar(t:project_changes_buf, '&modified', 0)
  call win_execute(bufwinid(t:project_changes_buf), 'setlocal nomodifiable')
endfunction

function! s:Open() abort
  let l:root = s:Root()
  if !isdirectory(l:root . '/.git') && !filereadable(l:root . '/.git')
    echoerr '当前文件不在 Git 仓库中'
    return
  endif
  if exists('t:project_changes_buf') && bufexists(t:project_changes_buf) && bufwinnr(t:project_changes_buf) > 0
    call s:Refresh()
    call win_gotoid(bufwinid(t:project_changes_buf))
    return
  endif
  let t:project_changes_root = l:root
  botright vertical 38new
  let t:project_changes_buf = bufnr()
  execute 'file Project-Changes'
  setlocal buftype=nofile bufhidden=hide noswapfile nobuflisted nowrap nonumber norelativenumber signcolumn=no
  nnoremap <silent><buffer> r :ProjectChanges<CR>
  nnoremap <silent><buffer> q :hide<CR>
  call s:Refresh()
  setlocal winfixwidth
endfunction

function! s:Close() abort
  if exists('t:project_changes_buf') && bufwinnr(t:project_changes_buf) > 0
    execute bufwinnr(t:project_changes_buf) . 'wincmd w'
    hide
  endif
endfunction

command! ProjectChanges call <SID>Open()
command! ProjectChangesRefresh call <SID>Refresh()
command! ProjectChangesClose call <SID>Close()
nnoremap <silent> <leader>ch :ProjectChanges<CR>
if has('gui_running')
  nnoremenu Workbench.Project\ Changes :ProjectChanges<CR>
endif
augroup ProjectChangesPanel
  autocmd!
  autocmd BufWritePost,BufFilePost * call <SID>Refresh()
  autocmd FocusGained * call <SID>Refresh()
augroup END
