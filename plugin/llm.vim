" Generic OpenAI-compatible LLM integration for gVim
if exists('g:loaded_gvim_llm')
  finish
endif
let g:loaded_gvim_llm = 1

let s:root = expand('<sfile>:p:h:h')
let s:config_path = s:root . '/llm-config.json'
if !filereadable(s:config_path)
  let s:config_path = expand('$HOME/vimfiles/llm-config.json')
endif
if !empty(get(g:, 'vim_llm_python', '')) && executable(g:vim_llm_python)
  let s:python = g:vim_llm_python
elseif executable('python')
  let s:python = 'python'
elseif executable('py')
  let s:python = 'py'
else
  let s:python = 'C:\Users\Lenovo\.workbuddy\binaries\python\versions\3.13.12\python.exe'
endif

function! s:Config() abort
  if !filereadable(s:config_path)
    throw 'LLM configuration file not found: ' . s:config_path
  endif
  return json_decode(join(readfile(s:config_path), "\n"))
endfunction

function! s:Show(response) abort
  let saved_eventignore = &eventignore
  try
    set eventignore=BufWinEnter,BufEnter
    new
  finally
    let &eventignore = saved_eventignore
  endtry
  setlocal buftype=nofile bufhidden=wipe noswapfile modifiable
  setlocal filetype=markdown
  call setline(1, split(a:response, "\n", 1))
  setlocal nomodifiable
  nnoremap <buffer> q :q<CR>
endfunction

function! s:OnExit(output, errors, input, job, status) abort
  let response = filereadable(a:output) ? join(readfile(a:output), "\n") : ''
  let detail = filereadable(a:errors) ? join(readfile(a:errors), "\n") : ''
  call delete(a:output)
  call delete(a:errors)
  call delete(a:input)
  if a:status != 0
    echohl ErrorMsg
    echom 'LLM request failed: ' . detail
    echohl None
    return
  endif
  call s:Show(response)
endfunction

function! s:Run(prompt, system) abort
  try
    let cfg = s:Config()
    if empty(get(cfg, 'api_key', ''))
      throw 'Please set api_key in ' . s:config_path
    endif
    let input = tempname()
    let output = tempname()
    let errors = tempname()
    call writefile(split(a:prompt, "\n", 1), input)
    let cmd = [
          \ s:python,
          \ s:root . '/llm_request.py',
          \ '--config', s:config_path,
          \ '--input', input,
          \ ]
    if !empty(a:system)
      let cmd += ['--system', a:system]
    endif
    let options = {
          \ 'out_io': 'file',
          \ 'out_name': output,
          \ 'err_io': 'file',
          \ 'err_name': errors,
          \ 'exit_cb': function('s:OnExit', [output, errors, input]),
          \ }
    let job = job_start(cmd, options)
    if type(job) != v:t_job
      call delete(input)
      call delete(output)
      call delete(errors)
      throw 'Unable to start the LLM request process'
    endif
    echom 'LLM request in progress...'
  catch
    echohl ErrorMsg
    echom v:exception
    echohl None
  endtry
endfunction

function! s:Chat() abort
  let question = input('Enter your question: ')
  if empty(question)
    return
  endif
  call s:Run(question, 'You are a senior software engineer. Answer concisely and accurately in English, and prefer runnable code.')
endfunction

function! s:Explain(start, end) abort
  let code = join(getline(a:start, a:end), "\n")
  let prompt = "Explain what the following code does, its key logic, and any potential issues:\n\n```\n" . code . "\n```"
  call s:Run(prompt, 'You are a senior software engineer. Explain the code concisely in English.')
endfunction

function! s:Status() abort
  let cfg = s:Config()
  let key_state = empty(get(cfg, 'api_key', '')) ? 'Not configured' : 'Configured'
  echom 'Endpoint: ' . get(cfg, 'base_url', '')
  echom 'Model: ' . get(cfg, 'model', '')
  echom 'API key: ' . key_state
endfunction

command! LLMChat call s:Chat()
command! LLMStatus call s:Status()
command! LLMExplain call s:Explain(line('.'), line('.'))
command! -range LLMExplainSelection call s:Explain(<line1>, <line2>)
