if has('nvim') | finish | endif
let g:dbs=get(g:,'dbs',{})
if type(g:dbs)==v:t_dict
  let g:dbs.Sandbox='sqlite:'.expand('~/.local/share/macvim-db/sandbox.sqlite')
endif
nnoremap <silent> <leader>db :DBUIToggle<CR>
if has('gui_running')
  nnoremenu Workbench.Database :DBUIToggle<CR>
endif
