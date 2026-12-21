if exists('g:loaded_workbench_file_icons')
  finish
endif
let g:loaded_workbench_file_icons = 1

" vim-devicons supplies the per-file-type icons in NERDTree.
" Do not replace names when the plugin or Nerd Font is unavailable.
if exists('*WebDevIconsGetFileTypeSymbol')
  let g:webdevicons_enable_nerdtree = 1
  let g:webdevicons_conceal_nerdtree_brackets = 1
  let g:webdevicons_enable_airline_statusline = 1
endif
