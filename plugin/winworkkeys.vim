if !has('win32') || has('nvim')
  finish
endif
if exists('g:loaded_windows_workbench_keys')
  finish
endif
let g:loaded_windows_workbench_keys = 1

" Windows project shortcuts. Ctrl-R intentionally replaces Vim redo.
nnoremap <silent> <C-R> :DevRun<CR>
inoremap <silent> <C-R> <Esc>:DevRun<CR>
xnoremap <silent> <C-R> <Esc>:DevRun<CR>

" Stop the running project; this does not close the current file.
nnoremap <silent> <C-S> :DevStop<CR>
inoremap <silent> <C-S> <Esc>:DevStop<CR>
xnoremap <silent> <C-S> <Esc>:DevStop<CR>
tnoremap <silent> <C-S> <C-W>:DevStop<CR>

if has('gui_running')
  nnoremenu Workbench.Run\ Project<Tab>Ctrl-R :DevRun<CR>
  nnoremenu Workbench.Stop\ Project<Tab>Ctrl-S :DevStop<CR>
endif
