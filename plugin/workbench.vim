if has('nvim') || exists('g:loaded_local_workbench') | finish | endif
let g:loaded_local_workbench=1
if has('win32')
  let $PATH .= ';' . expand('$HOME/vimfiles/bin')
else
  let $PATH .= ':' . expand('~/.sdkman/candidates/maven/current/bin') . ':' . expand('~/.nvm/versions/node/v24.18.0/bin')
endif
let s:term=0
function! s:Run(single) abort
  if &buftype!='' || empty(expand('%:p')) | echoerr '请先打开已保存的源文件' | return | endif
  if s:term>0 && bufexists(s:term) && term_getstatus(s:term)=~'running' | echo '已有程序在运行，按 F6 停止' | return | endif
  let file=expand('%:p')
  let dir=expand('%:p:h')
  let cmd=[]
  if !a:single
    let d=dir
    while 1
      if &ft=~# 'java\|kotlin\|^xml$\|groovy' && filereadable(d.'/pom.xml') && join(readfile(d.'/pom.xml')," ")=~'spring-boot'
        let l:mvn = has('win32') ? (filereadable(d . '/mvnw.cmd') ? d . '/mvnw.cmd' : 'mvn') : (executable(d . '/mvnw') ? './mvnw' : 'mvn')
        let cmd=[l:mvn,'spring-boot:run']
      elseif &ft=~# 'java\|kotlin\|groovy' && (filereadable(d.'/build.gradle')||filereadable(d.'/build.gradle.kts'))
        let grad=filereadable(d.'/build.gradle')?d.'/build.gradle':d.'/build.gradle.kts'
        if join(readfile(grad),' ')=~'org.springframework.boot'
          let l:gradle = has('win32') ? (filereadable(d . '/gradlew.bat') ? d . '/gradlew.bat' : 'gradle') : (executable(d . '/gradlew') ? './gradlew' : 'gradle')
          let cmd=[l:gradle,'bootRun']
        endif
      elseif &ft=~# 'javascript\|typescript\|vue\|json' && filereadable(d.'/package.json')
        let scripts=get(json_decode(join(readfile(d.'/package.json'),' ')),'scripts',{})
        for task in ['dev','start']
          if has_key(scripts,task) | let cmd=[has('win32') ? 'npm.cmd' : 'npm','run',task] | break | endif
        endfor
      endif
      if !empty(cmd) | let dir=d | break | endif
      if isdirectory(d.'/.git') || d==fnamemodify(d,':h') | break | endif
      let d=fnamemodify(d,':h')
    endwhile
  endif
  if empty(cmd)
    let exe=get({'java':'java','python':has('win32') ? 'python' : 'python3','javascript':has('win32') ? 'node.exe' : 'node','sh':has('win32') ? 'bash.exe' : 'bash','go':'go'},&ft,'')
    if &ft=='python'
      let d=dir
      while d!=#expand('~') && d!=#fnamemodify(d,':h')
        let l:venv = has('win32') ? d . '/.venv/Scripts/python.exe' : d . '/.venv/bin/python'
        if executable(l:venv) | let exe=l:venv | break | endif
        if isdirectory(d.'/.git') || filereadable(d.'/pyproject.toml') | break | endif
        let d=fnamemodify(d,':h')
      endwhile
    endif
    if empty(exe) | echoerr '没有匹配的运行配置' | return | endif
    let cmd=exe=='go'?['go','run',file]:[exe,file]
  endif
  if !executable(cmd[0]=~'^\./'?dir.'/'.cmd[0]:cmd[0]) | echoerr '未找到 '.cmd[0] | return | endif
  update
  let s:term=term_start(cmd,{'cwd':dir,'term_rows':12,'term_finish':'open','norestore':1})
  let g:workbench_last_term=s:term
endfunction
function! s:Stop() abort
  if s:term>0 && bufexists(s:term) && term_getstatus(s:term)=~'running' | call job_stop(term_getjob(s:term),'int') | endif
endfunction
function! s:Show(buf,chan,msg) abort
  if bufloaded(a:buf) | call appendbufline(a:buf,'$',a:msg) | endif
endfunction
function! s:Ask(first,last,selection,question) abort
  let helper=get(g:,'workbench_ai',expand('~/me/workspace/Siri授权/voice.sh'))
  if !executable(helper) | echoerr 'Configure g:workbench_ai with a local executable' | return | endif
  let prompt=empty(a:question)?input('GPT 问题：'):a:question
  if empty(prompt) | return | endif
  if a:selection
    let code=join(getline(a:first,a:last),"\n")
    if confirm('将选中的整行发送到 GPT，请先排除密钥和客户数据。',"&Send\n&Cancel",2)!=1 | return | endif
    let prompt.="\n".code
  endif
  botright 14new
  setlocal buftype=nofile bufhidden=wipe noswapfile wrap filetype=markdown
  nnoremap <buffer> q :close!<CR>
  let b=bufnr('%')
  call setline(1,'# GPT')
  let b:ai_job=job_start([helper],{'in_io':'pipe','out_cb':function('s:Show',[b]),'err_cb':function('s:Show',[b])})
  call ch_sendraw(job_getchannel(b:ai_job),prompt)
  call ch_close_in(job_getchannel(b:ai_job))
endfunction
command! -bang DevRun call <SID>Run(<bang>0)
command! DevStop call <SID>Stop()
command! -nargs=* -range=0 DevAsk call <SID>Ask(<line1>,<line2>,<range>,<q-args>)
nnoremap <silent> <F5> :DevRun<CR>
inoremap <F5> <Esc>:DevRun<CR>
nnoremap <silent> <F6> :DevStop<CR>
tnoremap <F6> <C-W>:DevStop<CR>
nnoremap <leader>rr :DevRun!<CR>
nnoremap <leader>ai :DevAsk<CR>
xnoremap <leader>ai :DevAsk<CR>
nnoremap <leader>gs :Git<CR>
nnoremap <leader>gl :Flog<CR>
nnoremap <leader>gh :Gclog -- %<CR>:copen<CR>
nnoremap <leader>gb :Git blame<CR>
nnoremap <leader>gd :Gvdiffsplit<CR>
nnoremap <leader>gc :Git commit<CR>
if has('gui_running')
  nnoremenu Workbench.Run<Tab>F5 :DevRun<CR>
  nnoremenu Workbench.Stop<Tab>F6 :DevStop<CR>
  nnoremenu Workbench.Ask\ GPT :DevAsk<CR>
  nnoremenu Workbench.Git\ History :Flog<CR>
  nnoremenu Workbench.File\ History :Gclog -- %<CR>:copen<CR>
endif
augroup WorkbenchLocal
 autocmd!
 autocmd FileType gitcommit setlocal nospell textwidth=72 colorcolumn=51,73
 autocmd FileType java,python,javascript,typescript,go setlocal cursorline
augroup END
