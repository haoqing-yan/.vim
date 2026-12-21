" Definition navigation for the Windows workbench. Keep generated tags outside Git.
let s:jobs = {}
let s:ready = {}
let s:dirty = {}

function! s:JavaRoot(buf) abort
  let dir = fnamemodify(bufname(a:buf), ':p:h')
  while dir !=# fnamemodify(dir, ':h') && dir !=? expand('~')
    if filereadable(dir . '/pom.xml') || filereadable(dir . '/build.gradle')
          \ || filereadable(dir . '/build.gradle.kts') || isdirectory(dir . '/.git')
          \ || filereadable(dir . '/.git')
      return substitute(dir, '\\', '/', 'g')
    endif
    let dir = fnamemodify(dir, ':h')
  endwhile
  return ''
endfunction

function! s:Finished(root, path, tmp, job, code) abort
  call remove(s:jobs, a:root)
  if a:code == 0 && getfsize(a:tmp) > 0 && rename(a:tmp, a:path) == 0
    let s:ready[a:root] = 1
  else
    echohl WarningMsg | echom 'Java tags failed: ' . a:root | echohl None
  endif
  if has_key(s:dirty, a:root)
    call remove(s:dirty, a:root)
    call s:Build(a:root, a:path)
  endif
endfunction

function! s:Build(root, path) abort
  if has_key(s:jobs, a:root)
    let s:dirty[a:root] = 1
    return
  endif
  let tmp = a:path . '.' . getpid() . '.tmp'
  let src = isdirectory(a:root . '/src') ? a:root . '/src' : a:root
  let cmd = [exepath('ctags'), '--options=NONE', '--languages=Java', '--links=no',
        \ '--exclude=.git', '--exclude=target', '--exclude=build', '--exclude=node_modules',
        \ '--sort=yes', '--fields=+n', '--excmd=pattern', '-R', '-f', tmp, src]
  let job = job_start(cmd, {'out_io': 'null', 'err_io': 'null',
        \ 'exit_cb': function('s:Finished', [a:root, a:path, tmp])})
  if job_status(job) ==# 'fail'
    echohl WarningMsg | echom 'Cannot start ctags' | echohl None
    return
  endif
  let s:jobs[a:root] = job
endfunction

function! s:Attach(buf, force) abort
  if getbufvar(a:buf, '&filetype') !=# 'java' || !executable('ctags')
    return ''
  endif
  let root = s:JavaRoot(a:buf)
  if empty(root) | return '' | endif
  let cache = substitute(expand('~/vimfiles'), '\\', '/', 'g') . '/cache/java-tags'
  if !isdirectory(cache) | call mkdir(cache, 'p') | endif
  let path = cache . '/' . sha256(tolower(root))[0:19] . '.tags'
  let tags = getbufvar(a:buf, '&tags')
  let escaped = escape(path, ' ,')
  if stridx(tags, escaped) < 0
    call setbufvar(a:buf, '&tags', escaped . (empty(tags) ? '' : ',' . tags))
  endif
  call setbufvar(a:buf, '&tagcase', 'match')
  if a:force || (!has_key(s:jobs, root) && (!has_key(s:ready, root) || !filereadable(path)))
    call s:Build(root, path)
  endif
  return path
endfunction

augroup workbench_java_tags
  autocmd!
  autocmd FileType java call <SID>Attach(bufnr('%'), 0)
  autocmd BufEnter *.java call <SID>Attach(bufnr('%'), 0)
  autocmd BufWritePost *.java call <SID>Attach(bufnr('%'), 1)
augroup END
command! JavaTags call <SID>Attach(bufnr('%'), 1)
for s:buf in getbufinfo({'bufloaded': 1})
  if s:buf.name =~? '\.java$' | call s:Attach(s:buf.bufnr, 0) | endif
endfor

function! VimConfigGoToDefinition() abort
  if exists(':LspDefinition') == 2
    for server in lsp#get_allowed_servers()
      if lsp#get_server_status(server) ==# 'running'
        LspDefinition
        return
      endif
    endfor
  endif
  let symbol = expand('<cword>')
  if &filetype ==# 'java'
    let path = s:Attach(bufnr('%'), 0)
    if !empty(path) && !filereadable(path)
      echo 'Building Java index; retry gd shortly.'
      return
    endif
  endif
  if !empty(symbol) && !empty(taglist('^\V' . escape(symbol, '\') . '\m$'))
    execute 'tjump ' . fnameescape(symbol)
    return
  endif
  let file = expand('<cfile>')
  if !empty(file) && (filereadable(file) || isdirectory(file))
    execute 'edit ' . fnameescape(file)
    return
  endif
  echohl WarningMsg
  echom 'Definition not found: ' . symbol . (&filetype ==# 'java' ? ' (refresh: :JavaTags; dependencies: JDT LS)' : '')
  echohl None
endfunction

" Without a semantic provider, list candidate references in the source window's
" location list. Use argv (not a shell) and keep the user's quickfix list intact.
function! s:RefLine(req, channel, line) abort
  let m = matchlist(a:line, '^\(.\{-}\):\(\d\+\):\(\d\+\):\(.*\)$')
  if empty(m) | return | endif
  let key = tolower(substitute(m[1], '\\', '/', 'g')) . ':' . m[2]
  if has_key(a:req.defs, key) && stridx(m[4], a:req.word, stridx(m[4], a:req.word) + strlen(a:req.word)) < 0
    return
  endif
  call add(a:req.items, {'filename': m[1], 'lnum': str2nr(m[2]), 'col': str2nr(m[3]), 'text': trim(m[4])})
endfunction

function! s:RefsDone(req, channel) abort
  if getwinvar(a:req.win, 'refs_request', 0) != a:req.id || winbufnr(a:req.win) != a:req.buf
    return
  endif
  if !empty(a:req.errors)
    echohl WarningMsg | echom 'Reference search: ' . a:req.errors[0] | echohl None
    if empty(a:req.items) | return | endif
  endif
  call setloclist(a:req.win, [], ' ', {'title': 'Java candidates: ' . a:req.word, 'items': a:req.items})
  if empty(a:req.items)
    call win_execute(a:req.win, 'lclose')
    echom 'No saved Java references found: ' . a:req.word
  elseif win_getid() == a:req.win && mode() !=# 'i'
    execute 'botright lopen ' . min([10, len(a:req.items)])
  else
    echom 'Java references ready: ' . a:req.word . ' (:lopen)'
  endif
endfunction

let s:ref_id = 0
function! VimConfigFindReferences() abort
  if exists(':LspReferences') == 2
    for server in lsp#get_allowed_servers()
      if lsp#get_server_status(server) ==# 'running' && lsp#capabilities#has_references_provider(server)
        LspReferences
        return
      endif
    endfor
  endif
  if &filetype !=# 'java'
    echo 'No reference provider for this file.'
    return
  endif
  let root = s:JavaRoot(bufnr('%'))
  let word = expand('<cword>')
  if empty(root) || empty(word) || !executable('rg')
    echo 'Java references require a project, an identifier and ripgrep.'
    return
  endif
  let defs = {}
  for tag in taglist('^\V' . escape(word, '\') . '\m$')
    if has_key(tag, 'line') && tag.name ==# word
      let defs[tolower(substitute(fnamemodify(tag.filename, ':p'), '\\', '/', 'g')) . ':' . tag.line] = 1
    endif
  endfor
  let s:ref_id += 1
  let w:refs_request = s:ref_id
  let req = {'id': s:ref_id, 'win': win_getid(), 'buf': bufnr('%'), 'word': word,
        \ 'defs': defs, 'items': [], 'errors': []}
  let cmd = [exepath('rg'), '--no-config', '--vimgrep', '--color=never', '--sort=path',
        \ '-g', '*.java', '-g', '!**/target/**', '-g', '!**/build/**', '-s', '-F', '-w', '--', word, root]
  let w:refs_job = job_start(cmd, {'in_io': 'null', 'out_cb': function('s:RefLine', [req]),
        \ 'err_cb': {ch, msg -> add(req.errors, msg)}, 'close_cb': function('s:RefsDone', [req])})
  if job_status(w:refs_job) ==# 'fail'
    echohl WarningMsg | echom 'Cannot start ripgrep' | echohl None
  endif
endfunction

nnoremap <silent> gr :call VimConfigFindReferences()<CR>
nnoremap <silent> <S-F12> :call VimConfigFindReferences()<CR>
nnoremap <silent> <A-F7> :call VimConfigFindReferences()<CR>
nnoremap <silent> gd :call VimConfigGoToDefinition()<CR>
nnoremap <silent> <F12> :call VimConfigGoToDefinition()<CR>
nnoremap <silent> <C-LeftMouse> <LeftMouse>:call VimConfigGoToDefinition()<CR>
inoremap <silent> <C-LeftMouse> <LeftMouse><C-o>:call VimConfigGoToDefinition()<CR>
