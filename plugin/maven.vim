" Maven import for Java, and local coordinate completion for pom.xml.
if exists('g:loaded_workbench_maven') | finish | endif
let g:loaded_workbench_maven = 1
let s:server = 'eclipse-jdt-ls'
let s:java = {'import': {'maven': {'enabled': v:true}},
      \ 'configuration': {'updateBuildConfiguration': 'automatic'},
      \ 'completion': {'enabled': v:true, 'maxResults': 100}}
if filereadable(expand('~/.m2/settings.xml'))
  let s:java.configuration.maven = {'userSettings': expand('~/.m2/settings.xml')}
endif
let g:lsp_settings = get(g:, 'lsp_settings', {})
let s:jdt = get(g:lsp_settings, s:server, {})
call extend(s:jdt, {'initialization_options': {'settings': {'java': s:java}},
      \ 'workspace_config': {'java': s:java}}, 'keep')
let g:lsp_settings[s:server] = s:jdt

" vim-lsp does not forward XML saves to a Java-only server by default.
function! s:PomSaved() abort
  if !exists('*lsp#get_server_names') || index(lsp#get_server_names(), s:server) < 0
        \ || lsp#get_server_status(s:server) !=# 'running'
    return
  endif
  let uri = lsp#utils#path_to_uri(expand('%:p'))
  let root = lsp#get_server_root_uri(s:server)
  if empty(root) || stridx(tolower(uri), tolower(substitute(root, '/\?$', '/', ''))) != 0
    return
  endif
  let change = {'uri': uri, 'type': 2}
  call lsp#callbag#pipe(lsp#notification(s:server, {
        \ 'method': 'workspace/didChangeWatchedFiles', 'params': {'changes': [change]}}),
        \ lsp#callbag#subscribe())
endfunction

" Index installed POMs once in the background, never during a keystroke.
let s:repo = substitute(get(g:, 'maven_local_repository', expand('~/.m2/repository')), '\\', '/', 'g')
let s:repo = substitute(s:repo, '/\+$', '', '')
let s:catalog = {}
let s:artifacts = {}
let s:indexed = 0
function! s:PomFound(channel, path) abort
  let path = substitute(a:path, '\\', '/', 'g')
  if stridx(tolower(path), tolower(s:repo) . '/') != 0 | return | endif
  let parts = split(strpart(path, strlen(s:repo) + 1), '/')
  if len(parts) < 4 | return | endif
  let group = join(parts[:-4], '.')
  let artifact = parts[-3]
  let ver = parts[-2]
  if !has_key(s:catalog, group) | let s:catalog[group] = {} | endif
  if !has_key(s:catalog[group], artifact) | let s:catalog[group][artifact] = {} | endif
  let s:catalog[group][artifact][ver] = 1
  if !has_key(s:artifacts, artifact) | let s:artifacts[artifact] = {} | endif
  let s:artifacts[artifact][group] = 1
endfunction

function! s:Index(refresh) abort
  if !isdirectory(s:repo) || !exists('*job_start') || (s:indexed && !a:refresh)
    return
  endif
  if exists('s:job') && job_status(s:job) ==# 'run' | return | endif
  let cmd = has('win32') ? [$SystemRoot . '/System32/where.exe', '/R', tr(s:repo, '/', '\'), '*.pom']
        \ : ['find', s:repo, '-type', 'f', '-name', '*.pom']
  let s:catalog = {}
  let s:artifacts = {}
  let s:job = job_start(cmd, {'out_cb': function('s:PomFound'), 'err_io': 'null'})
  let s:indexed = job_status(s:job) !=# 'fail'
endfunction

let s:tags = split('project modelVersion parent groupId artifactId version packaging name description url properties dependencies dependency dependencyManagement type classifier scope optional exclusions exclusion build plugins plugin pluginManagement configuration executions execution id phase goals goal modules module profiles profile activation repositories repository pluginRepositories pluginRepository resources resource directory filtering includes include excludes exclude relativePath finalName sourceDirectory testSourceDirectory distributionManagement reporting')
let s:values = {'scope': split('compile provided runtime test system import'),
      \ 'packaging': split('jar war pom ear maven-plugin'), 'type': split('jar pom war test-jar'),
      \ 'optional': ['true', 'false'], 'modelVersion': ['4.0.0'],
      \ 'phase': split('validate initialize generate-sources compile test package verify install deploy')}
function! s:Candidates(tag, ctx) abort
  if a:tag ==# 'groupId' | return sort(keys(s:catalog)) | endif
  if has_key(s:values, a:tag) | return s:values[a:tag] | endif
  if index(['artifactId', 'version'], a:tag) < 0 | return [] | endif
  " Do not borrow groupId or artifactId from a previous dependency.
  let lines = getline(max([1, a:ctx.lnum - 60]), a:ctx.lnum)
  let lines[-1] = a:ctx.typed
  let block = split(join(lines, ' '), '<\%(dependency\|plugin\|parent\|exclusion\|project\)\>[^>]*>')[-1]
  let group = matchstr(block, '<groupId>\s*\zs[^<[:space:]]\+')
  if empty(group) && block =~# '<artifactId>maven-' | let group = 'org.apache.maven.plugins' | endif
  let artifacts = get(s:catalog, group, {})
  if a:tag ==# 'artifactId' | return sort(keys(artifacts)) | endif
  let artifact = matchstr(block, '<artifactId>\s*\zs[^<[:space:]]\+')
  return sort(keys(get(artifacts, artifact, {})), function('s:Newest'))
endfunction

" Compare numeric segments instead of sorting 3.9 above 3.10.
function! s:Newest(a, b) abort
  let x = split(a:a, '[._-]')
  let y = split(a:b, '[._-]')
  for i in range(min([len(x), len(y)]))
    if x[i] ==# y[i] | continue | endif
    if x[i] =~# '^\d\+$' && y[i] =~# '^\d\+$'
      return str2nr(x[i]) > str2nr(y[i]) ? -1 : 1
    endif
    return x[i] ># y[i] ? -1 : 1
  endfor
  if len(x) == len(y) | return 0 | endif
  let tail = len(x) > len(y) ? x[len(y)] : y[len(x)]
  return (len(x) > len(y) ? -1 : 1) * (tail =~# '^\d' ? 1 : -1)
endfunction

" Search a whole dependency by artifact name (e.g. 'dep gson').
function! s:Dependencies(query) abort
  let q = tolower(a:query)
  if strlen(q) < 2 | return [] | endif
  let names = filter(keys(s:artifacts), {_, n -> stridx(tolower(n), q) >= 0})
  call sort(names, {a,b -> stridx(tolower(a),q) == stridx(tolower(b),q) ? strlen(a) - strlen(b) : stridx(tolower(a),q) - stridx(tolower(b),q)})
  let result = []
  for artifact in names
    for group in sort(keys(s:artifacts[artifact]))
      for ver in sort(keys(s:catalog[group][artifact]), function('s:Newest'))
        let gav = group . ':' . artifact . ':' . ver
        if gav !~# '^[a-zA-Z0-9_.:+-]\+$' | continue | endif
        call add(result, {'word': gav, 'abbr': artifact . '  ' . ver . '  (' . group . ')', 'menu': '[Dependency]', 'dup': 1})
        if len(result) >= 100 | return result | endif
      endfor
    endfor
  endfor
  return result
endfunction

function! s:Filter(matches, start, base) abort
  let items = a:matches.items
  if !empty(items) && items[0].menu ==# '[Dependency]'
    return [items, [a:start]]
  endif
  let prefix = tolower(a:base)
  let direct = filter(copy(items), {_, v -> stridx(tolower(v.word), prefix) == 0})
  if strlen(prefix) > 1 && prefix !~# '^\d'
    let direct += filter(copy(items), {_, v -> stridx(tolower(v.word), prefix) > 0})
  endif
  return [direct, empty(direct) ? [] : [a:start]]
endfunction

function! WorkbenchPomExpand() abort
  if expand('%:t') !=? 'pom.xml' | return | endif
  let n = line('.')
  let pad = matchstr(getline(n), '^\s*')
  let body = pad . (&expandtab ? repeat(' ', shiftwidth()) : "\t")
  let text = trim(getline(n))
  let parts = ['', '', '']
  if text =~# '^dep\s\+[a-zA-Z0-9_.:+-]\+$'
    let parts = split(matchstr(text, '\S\+$'), ':')
    if len(parts) != 3 || !has_key(get(get(s:catalog, parts[0], {}), parts[1], {}), parts[2]) | return | endif
  elseif index(['dep', '<dep', '<dependency'], text) < 0
    return
  endif
  call setline(n, pad . '<dependency>')
  call append(n, [body . '<groupId>' . parts[0] . '</groupId>',
        \ body . '<artifactId>' . parts[1] . '</artifactId>',
        \ body . '<version>' . parts[2] . '</version>', pad . '</dependency>'])
  if empty(parts[0])
    call cursor(n + 1, strlen(body . '<groupId>') + 1)
  else
    call cursor(n + 4, strlen(getline(n + 4)) + 1)
  endif
endfunction

function! s:Complete(opt, ctx) abort
  if expand('%:t') !=? 'pom.xml' || &buftype !=# '' | return | endif
  let prefix = matchstr(a:ctx.typed, '[a-zA-Z0-9_.-]*$')
  let before = strpart(a:ctx.typed, 0, strlen(a:ctx.typed) - strlen(prefix))
  if before =~# '^\s*dep\s\+$' && strpart(getline('.'), a:ctx.col - 1) =~# '^\s*$'
    call asyncomplete#complete(a:opt.name, a:ctx, a:ctx.col - strlen(prefix), s:Dependencies(prefix), 1)
    return
  elseif before =~# '<$'
    let words = s:tags
  else
    let tag = matchstr(before, '<\zs\w\+\ze>\s*$')
    let words = s:Candidates(tag, a:ctx)
  endif
  let items = map(copy(words), {_, w -> {'word': w, 'menu': '[Maven]', 'icase': 1}})
  call asyncomplete#complete(a:opt.name, a:ctx, a:ctx.col - strlen(prefix), items)
endfunction

function! s:SetupPom() abort
  let b:asyncomplete_refresh_pattern = '[a-zA-Z0-9_.-]\+$'
  call s:Index(0)
endfunction
command! MavenRefresh call <SID>Index(1)
augroup workbench_maven
  autocmd!
  autocmd BufReadPost,BufNewFile pom.xml call <SID>SetupPom()
  autocmd BufWritePost pom.xml call <SID>PomSaved()
  autocmd User asyncomplete_setup call asyncomplete#register_source({
        \ 'name': 'maven', 'allowlist': ['xml', 'maven', 'pom'], 'filter': function('s:Filter'),
        \ 'triggers': {'*': ['<', '>']}, 'completor': function('s:Complete')})
augroup END
