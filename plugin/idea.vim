" Local editing keys for Java and Maven. Leave other filetypes alone.
if exists('g:loaded_workbench_idea') | finish | endif
let g:loaded_workbench_idea = 1

function! s:JavaFilter(matches, start, base) abort
  let items = a:matches.items
  if !empty(a:base)
    let prefix = tolower(a:base)
    let direct = filter(copy(items), {_, v -> stridx(tolower(v.word), prefix) == 0})
    let other = filter(copy(items), {_, v -> stridx(tolower(v.word), prefix) != 0})
    let items = direct + matchfuzzy(other, a:base, {'key': 'word'})
  endif
  return [items, empty(items) ? [] : [a:start]]
endfunction

function! s:JavaSource() abort
  let name = 'asyncomplete_lsp_eclipse-jdt-ls'
  if exists('*matchfuzzy') && exists('*asyncomplete#get_source_names') && index(asyncomplete#get_source_names(), name) >= 0
    let source = asyncomplete#get_source_info(name)
    if !has_key(source, 'filter') | let source.filter = function('s:JavaFilter') | endif
  endif
endfunction

function! s:JavaTemplate() abort
  let n = line('.')
  let pad = matchstr(getline(n), '^\s*')
  let key = trim(getline(n))
  if key ==# 'psvm'
    let body = pad . (&expandtab ? repeat(' ', shiftwidth()) : "\t")
    call setline(n, pad . 'public static void main(String[] args) {')
    call append(n, [body, pad . '}'])
    call cursor(n + 1, strlen(body) + 1)
  elseif key ==# 'sout' || key ==# 'serr'
    let text = pad . (key ==# 'sout' ? 'System.out' : 'System.err') . '.println('
    call setline(n, text . ');')
    call cursor(n, strlen(text) + 1)
  endif
endfunction

function! s:Accept(tab) abort
  let left = strpart(getline('.'), 0, col('.') - 1)
  let right = strpart(getline('.'), col('.') - 1)
  let menu = pumvisible()
  if a:tab && (!menu || empty(v:completed_item)) && right =~# '^\s*$'
    if &ft ==# 'java' && left =~# '^\s*\%(sout\|serr\|psvm\)$' && synIDattr(synIDtrans(synID(line('.'), col('.')-1, 1)), 'name') !~? 'comment\|string'
      return (menu ? "\<C-e>" : '') . "\<Cmd>call " . expand('<SID>') . "JavaTemplate()\<CR>"
    elseif expand('%:t') ==? 'pom.xml' && left =~# '^\s*<\?dep$'
      return (menu ? "\<C-e>" : '') . "\<Cmd>call WorkbenchPomExpand()\<CR>"
    endif
  endif
  if !menu
    if !a:tab
      return "\<CR>" . (exists('b:autopairs_enabled') && get(g:, 'AutoPairsMapCR', 0) ? "\<Plug>AutoPairsReturn" : '')
    endif
    if expand('%:t') ==? 'pom.xml' && right =~# '^</\%(groupId\|artifactId\)>' && getline(line('.')+1) =~# '^\s*<\%(artifactId\|version\)></'
      return "\<Cmd>call cursor(line('.')+1, matchend(getline(line('.')+1), '>')+1)\<CR>"
    endif
    return "\<Tab>"
  endif
  let info = complete_info(['selected', 'items'])
  if info.selected < 0 | return "\<C-n>\<C-y>" | endif
  let item = info.items[info.selected]
  let accept = "\<C-y>"
  if &ft ==# 'java' && item.kind ==# 'method' && item.word =~# '^\k\+$' && item.abbr =~# '(' && right !~# '^\s*(' && left !~# '::\k*$' && left !~# '^\s*import\>'
    return accept . '()' . (item.abbr =~# '()' ? '' : "\<Left>")
  endif
  if expand('%:t') ==? 'pom.xml' && empty(trim(right))
    if item.menu ==# '[Dependency]' || (item.menu ==# '[Maven]' && item.word ==# 'dependency' && left =~# '^\s*<\w*$')
      return accept . "\<Cmd>call WorkbenchPomExpand()\<CR>"
    elseif item.menu ==# '[Maven]' && left =~# '<\w*$' && item.word =~# '^\w\+$'
      let close = '</' . item.word . '>'
      return accept . '>' . close . repeat("\<Left>", strlen(close))
    endif
  endif
  return accept
endfunction

function! s:Keys() abort
  if &buftype !=# '' || (&ft !=# 'java' && expand('%:t') !=? 'pom.xml') | return | endif
  if &ft ==# 'java' | call s:JavaSource() | endif
  if get(b:, 'workbench_idea_keys', 0) | return | endif
  let b:workbench_idea_keys = 1
  setlocal completeopt=menuone,noinsert
  " Flush pending insert text before evaluating the cursor and popup state.
  inoremap <buffer> <Tab> <Ignore><Plug>(WorkbenchIdeaTab)
  inoremap <buffer> <expr> <Plug>(WorkbenchIdeaTab) <SID>Accept(1)
  inoremap <buffer> <expr> <CR> <SID>Accept(0)
  inoremap <buffer> <expr> <Down> pumvisible() ? "\<C-n>" : "\<Down>"
  inoremap <buffer> <expr> <Up> pumvisible() ? "\<C-p>" : "\<Up>"
endfunction

function! s:JavaKeys() abort
  if &buftype !=# '' | return | endif
  nnoremap <silent><buffer> <C-b> :call VimConfigGoToDefinition()<CR>
  nnoremap <silent><buffer> <M-CR> :LspCodeAction<CR>
  nnoremap <silent><buffer> <S-F6> :LspRename<CR>
  nnoremap <silent><buffer> <C-M-l> :LspDocumentFormat<CR>
  inoremap <silent><buffer> <C-p> <Cmd>LspSignatureHelp<CR>
  inoremap <silent><buffer> <M-CR> <Esc>:LspCodeAction<CR>
endfunction
augroup workbench_idea
  autocmd!
  autocmd FileType java call <SID>JavaKeys()
  " Install after AutoPairs has initialized its buffer-local Return mapping.
  autocmd InsertEnter * call <SID>Keys()
augroup END
