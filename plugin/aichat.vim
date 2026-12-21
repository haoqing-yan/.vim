if exists('g:loaded_gvim_ai_chat')
  finish
endif
let g:loaded_gvim_ai_chat = 1

let s:root = expand('<sfile>:p:h:h')
let s:config_path = filereadable(s:root . '/llm-config.json') ? s:root . '/llm-config.json' : expand('$HOME/vimfiles/llm-config.json')
let s:python = get(g:, 'vim_llm_python', '')
if empty(s:python)
  let s:python = executable('python') ? 'python' : 'C:\Users\Lenovo\.workbuddy\binaries\python\versions\3.13.12\python.exe'
endif

function! s:Append(buf, text) abort
  if !bufexists(a:buf) | return | endif
  call appendbufline(a:buf, '$', split(a:text, "\n", 1))
  call appendbufline(a:buf, '$', [''])
  call setbufvar(a:buf, '&modified', 0)
  if bufwinnr(a:buf) > 0
    call win_execute(bufwinid(a:buf), 'normal! G')
  endif
endfunction

function! s:Done(buf, output, errors, input, job, status) abort
  let l:answer = filereadable(a:output) ? join(readfile(a:output), "\n") : ''
  let l:detail = filereadable(a:errors) ? join(readfile(a:errors), "\n") : ''
  call delete(a:output) | call delete(a:errors) | call delete(a:input)
  if a:status != 0
    call s:Append(a:buf, 'AI 请求失败: ' . l:detail)
  elseif empty(l:answer)
    call s:Append(a:buf, 'AI 没有返回内容。')
  else
    call s:Append(a:buf, 'AI ›\n' . l:answer)
  endif
  if bufexists(a:buf)
    call setbufvar(a:buf, 'ai_busy', 0)
    call setbufvar(a:buf, '&modified', 0)
  endif
endfunction

function! s:Ask(text) abort
  let l:text = trim(a:text)
  if empty(l:text) | return | endif
  let l:buf = bufnr('%')
  if getbufvar(l:buf, 'ai_busy', 0)
    call s:Append(l:buf, '请等待上一条回复完成。')
    return
  endif
  if l:text ==# '/clear'
    call setbufvar(l:buf, 'ai_turns', [])
    call deletebufline(l:buf, 2, '$')
    call s:Append(l:buf, '对话已清空。')
    return
  endif
  let l:turns = getbufvar(l:buf, 'ai_turns', [])
  call add(l:turns, '用户：' . l:text)
  call setbufvar(l:buf, 'ai_turns', l:turns[-10:])
  call s:Append(l:buf, '你 › ' . l:text)
  let l:input = tempname() | let l:output = tempname() | let l:errors = tempname()
  call writefile([join(['你是一个资深软件工程师，使用中文回答，回答要准确、简洁，并优先给出可执行代码。'] + l:turns, "\n")], l:input)
  let l:cmd = [s:python, s:root . '/llm_request.py', '--config', s:config_path, '--input', l:input]
  let l:options = {'out_io': 'file', 'out_name': l:output, 'err_io': 'file', 'err_name': l:errors, 'exit_cb': function('s:Done', [l:buf, l:output, l:errors, l:input])}
  let l:job = job_start(l:cmd, l:options)
  if type(l:job) != v:t_job
    call delete(l:input) | call delete(l:output) | call delete(l:errors)
    call s:Append(l:buf, '无法启动 AI 请求进程。')
    return
  endif
  call setbufvar(l:buf, 'ai_busy', 1)
endfunction

function! s:Open() abort
  if exists('t:ai_chat_buf') && bufexists(t:ai_chat_buf) && bufwinnr(t:ai_chat_buf) > 0
    call win_gotoid(bufwinid(t:ai_chat_buf))
    normal! G
    startinsert!
    return
  endif
  botright vertical 42new
  wincmd L
  let t:ai_chat_buf = bufnr('%')
  execute 'file AI-Chat'
  setlocal buftype=prompt bufhidden=hide noswapfile nobuflisted undolevels=-1 wrap linebreak signcolumn=no nonumber norelativenumber
  let b:ai_turns = [] | let b:ai_busy = 0
  call prompt_setprompt(bufnr('%'), '你 › ')
  call prompt_setcallback(bufnr('%'), function('s:Ask'))
  call setline(1, ['AI 对话  ·  Enter 发送  ·  /clear 清空', ''])
  nnoremap <silent><buffer> q :hide<CR>
  nnoremap <silent><buffer> <Esc> :hide<CR>
  setlocal winfixwidth nomodified
  normal! G
  startinsert!
endfunction

function! s:Focus() abort
  call s:Open()
endfunction

command! AIChatPanel call <SID>Open()
command! AIChatFocus call <SID>Focus()
nnoremap <silent> <leader>ac :AIChatPanel<CR>
if has('gui_running')
  nnoremenu Workbench.AI\ Chat :AIChatPanel<CR>
endif
