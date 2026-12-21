if exists('g:loaded_recent_files_folders')
  finish
endif
let g:loaded_recent_files_folders = 1

let s:recent_store = expand('$HOME/vimfiles/recent-files.json')
let g:recent_files = []
let g:recent_folders = []
let g:recent_limit = 20

function! s:Load() abort
  if !filereadable(s:recent_store)
    return
  endif
  try
    let l:data = json_decode(join(readfile(s:recent_store), "\n"))
    if type(l:data) == v:t_list
      " Legacy format: the file was a plain list of recent file paths.
      let g:recent_files = l:data
    elseif type(l:data) == v:t_dict
      let g:recent_files = get(l:data, 'files', [])
      let g:recent_folders = get(l:data, 'folders', [])
    endif
  catch
    let g:recent_files = []
    let g:recent_folders = []
  endtry
  if type(g:recent_files) != v:t_list | let g:recent_files = [] | endif
  if type(g:recent_folders) != v:t_list | let g:recent_folders = [] | endif
endfunction

function! s:Save() abort
  let l:parent = fnamemodify(s:recent_store, ':h')
  if !isdirectory(l:parent)
    call mkdir(l:parent, 'p')
  endif
  let l:data = {'files': g:recent_files, 'folders': g:recent_folders}
  call writefile([json_encode(l:data)], s:recent_store)
endfunction

function! s:Add(list_name, value) abort
  let l:value = fnamemodify(a:value, ':p')
  if empty(l:value)
    return
  endif
  let l:list = get(g:, a:list_name)
  call filter(l:list, 'v:val !=# l:value')
  call insert(l:list, l:value)
  if len(l:list) > g:recent_limit
    call remove(l:list, g:recent_limit, -1)
  endif
  let g:[a:list_name] = l:list
  call s:Save()
endfunction

function! g:AddRecentFile() abort
  let l:file = expand('<afile>:p')
  if empty(l:file) || !filereadable(l:file) || &buftype !=# ''
    return
  endif
  call s:Add('recent_files', l:file)
  call g:AddRecentFolder(fnamemodify(l:file, ':h'))
endfunction

function! g:AddRecentFolder(folder) abort
  if isdirectory(a:folder)
    call s:Add('recent_folders', a:folder)
  endif
endfunction

function! g:RecentOpenFile(index) abort
  if a:index < 0 || a:index >= len(g:recent_files) | return | endif
  let l:file = g:recent_files[a:index]
  if filereadable(l:file)
    execute 'edit ' . fnameescape(l:file)
  else
    echohl WarningMsg | echom 'Recent file no longer exists: ' . l:file | echohl None
  endif
endfunction

function! g:RecentOpenFolder(index) abort
  if a:index < 0 || a:index >= len(g:recent_folders) | return | endif
  let l:folder = g:recent_folders[a:index]
  if !isdirectory(l:folder)
    echohl WarningMsg | echom 'Recent folder no longer exists: ' . l:folder | echohl None
    return
  endif
  call g:AddRecentFolder(l:folder)
  execute 'tcd ' . fnameescape(l:folder)
  if exists(':NERDTree') == 2
    execute 'NERDTree ' . fnameescape(l:folder)
  endif
endfunction

function! s:Choose(title, items, action) abort
  if empty(a:items)
    echom 'No recent ' . (a:action ==# 'file' ? 'files' : 'folders') . '.'
    return
  endif
  let l:display = []
  for l:index in range(len(a:items))
    call add(l:display, printf('%2d  %s', l:index + 1, a:items[l:index]))
  endfor
  let l:choice = inputlist([a:title] + l:display)
  if l:choice >= 1 && l:choice <= len(a:items)
    if a:action ==# 'file'
      call g:RecentOpenFile(l:choice - 1)
    else
      call g:RecentOpenFolder(l:choice - 1)
    endif
  endif
endfunction

function! g:ShowRecentFiles() abort
  call s:Load()
  call s:Choose('Recent files (choose a number):', g:recent_files, 'file')
endfunction

function! g:ShowRecentFolders() abort
  call s:Load()
  call s:Choose('Recent folders (choose a number):', g:recent_folders, 'folder')
endfunction

command! RecentFiles call g:ShowRecentFiles()
command! RecentFolders call g:ShowRecentFolders()

function! s:RefreshMenu() abort
  if !has('gui_running') | return | endif
  silent! aunmenu File.Recent\ Files
  silent! aunmenu File.Recent\ Folders
  menu <silent> File.Recent\ Files :RecentFiles<CR>
  menu <silent> File.Recent\ Folders :RecentFolders<CR>
endfunction

call s:Load()
call s:RefreshMenu()
augroup recent_files_folders
  autocmd!
  autocmd BufReadPost,BufNewFile * call g:AddRecentFile()
  autocmd DirChanged * call g:AddRecentFolder(getcwd())
  autocmd GUIEnter * call s:RefreshMenu()
augroup END
