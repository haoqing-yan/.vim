if !has('gui_macvim') | finish | endif
function! s:Done(b,q,ch) abort
  let lines=[]
  while ch_status(a:ch,{'part':'out'}) ==# 'buffered'
    call add(lines,ch_read(a:ch))
  endwhile
  if !bufexists(a:b) | return | endif
  let answer=join(lines,"\n")
  if empty(answer)
    let lines=['请求失败，请检查登录和网络后重试。']
  else
    let turns=getbufvar(a:b,'turns')+[a:q."\n助手：".answer]
    call setbufvar(a:b,'turns',turns[max([0,len(turns)-5]):])
  endif
  call appendbufline(a:b,len(getbufline(a:b,1,'$'))-1,['AI › '.remove(lines,0)]+lines+[''])
  call setbufvar(a:b,'busy',0)
  call setbufvar(a:b,'&modified',0)
endfunction
function! s:Ask(text) abort
  if trim(a:text)==# '' | return | endif
  if b:busy | call append(line('$')-1,'请等待上一条回复后再发送。') | return | endif
  if a:text==# '/clear'
    let b:turns=[]
    call deletebufline(bufnr(),2,line('$')-1)
    setlocal nomodified
    return
  endif
  let helper=get(g:,'workbench_ai',expand('~/me/workspace/Siri授权/voice.sh'))
  if !executable(helper) | call append(line('$')-1,'请配置 g:workbench_ai') | return | endif
  let q='用户：'.a:text
  let b:busy=1
  let b:job=job_start([helper],{'in_io':'pipe','out_io':'pipe','err_io':'null','close_cb':function('s:Done',[bufnr(),q])})
  if job_status(b:job)==# 'fail' | let b:busy=0 | call append(line('$')-1,'启动失败') | return | endif
  call ch_sendraw(b:job,join(['你是 MacVim 编程助手，回答最后一个问题。']+b:turns+[q],"\n"))
  call ch_close_in(b:job)
endfunction
function! s:Chat() abort
  let bnr=get(t:,'chat_id',-1)
  if bnr>0 && bufwinnr(bnr)>0
    call win_execute(bufwinid(bnr),'hide')
    return
  endif
  for w in getwininfo()
    if w.tabnr==tabpagenr() && getbufvar(w.bufnr,'&ft')==# 'nerdtree' && w.width>30
      call win_execute(w.winid,'vertical resize 28')
    endif
  endfor
  botright vertical 40new
  if bnr>0 && bufexists(bnr)
    execute 'buffer '.bnr
  else
    let t:chat_id=bufnr()
    execute 'file AI-Chat-'.bufnr()
    setlocal buftype=prompt bufhidden=hide nobuflisted noswapfile noundofile undolevels=-1
    let b:turns=[] | let b:busy=0
    call prompt_setprompt(bufnr(),'你 › ')
    call prompt_setcallback(bufnr(),function('s:Ask'))
    call setline(1,['AI 对话   ·   Enter 发送   /clear 清空',''])
    setlocal nomodified
    nnoremap <silent><buffer> q :hide<CR>
  endif
  setlocal winfixwidth nonumber norelativenumber wrap linebreak signcolumn=no
  normal! G
  startinsert!
endfunction
function! s:Focus() abort
  let id=get(t:,'chat_id',-1)
  if id>0 && bufwinnr(id)>0
    call win_gotoid(bufwinid(id))
    normal! G
    startinsert!
  else
    call s:Chat()
  endif
endfunction
command! AIChatFocus call <SID>Focus()
command! AIChat call <SID>Chat()
nnoremap <silent> <leader>ac :AIChat<CR>
if has('gui_running') | nnoremenu Workbench.AI\ Chat :AIChat<CR> | endif
