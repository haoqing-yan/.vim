if has('nvim') | finish | endif
let $PATH='/opt/homebrew/bin:'.$PATH
let s:base=expand('<sfile>:p:h:h').'/workbench/'
function! s:Root() abort
 let d=expand('%:p:h')
 let base=''
 while d!=#fnamemodify(d,':h') && d!=#expand('~')
  if isdirectory(d.'/.git') || filereadable(d.'/.git') | return d | endif
  for mark in ['pyproject.toml','setup.py','requirements.txt','pom.xml','settings.gradle','settings.gradle.kts','build.gradle','package.json','build.gradle.kts']
   if filereadable(d.'/'.mark) | let base=d | endif
  endfor
  let d=fnamemodify(d,':h')
 endwhile
 return empty(base)?expand('%:p:h'):base
endfunction
function! s:Calls(full) abort
 if index(['java','python'],&ft)<0 | echoerr '请打开 Java 或 Python 源文件' | return | endif
 let dir=s:Root()
 if dir==#expand('~') || dir=='/' | echoerr '请在项目目录中运行' | return | endif
 let file=s:base.'calls-'.sha256(dir.&ft)[0:9].'.svg'
 let res=system(join(map([s:base.'.venv/bin/python',s:base.(&ft=='python'?'pycalls.py':'calls.py'),dir,a:full?'ALL':expand('%:p'),file],'shellescape(v:val)')))
 if v:shell_error | echoerr res | return | endif
 let entries=json_decode(res)
 if empty(entries) | echo '未找到可解析的调用，检查项目根目录和已保存代码' | return | endif
 call setqflist([], ' ', {'title':'Service calls · '.dir,'items':entries})
 botright copen 9
 call system('open -a "Google Chrome" '.shellescape(file))
endfunction
function! s:Search(word) abort
 let pat=empty(a:word)?input('查找文本: '):a:word
 if empty(pat) | return | endif
 call fzf#vim#grep('rg --no-heading --column --line-number --color=always --smart-case -F -- '.shellescape(pat).' '.shellescape(s:Root()),1,{},0)
endfunction
command! WorkFiles call <SID>Files()
command! WorkSearch call <SID>Search('')
command! -bang ServiceGraph call <SID>Calls(<bang>0)
nnoremap <silent> <leader>sg :ServiceGraph<CR>
nnoremap <silent> <leader>sG :ServiceGraph!<CR>
nnoremap <silent> <leader>ff :call fzf#vim#files(<SID>Root(),{},0)<CR>
nnoremap <silent> <leader>fg :call <SID>Search('')<CR>
nnoremap <silent> <leader>fw :call <SID>Search(expand('<cword>'))<CR>
nnoremap <silent> <leader>fl :BLines<CR>
nnoremap <silent> <leader>fs :LspDocumentSymbol<CR>
nnoremap <silent> <leader>fr :History<CR>
if has('gui_running')
 nnoremenu Workbench.Service\ Graph :ServiceGraph<CR>
 nnoremenu Workbench.Project\ Graph :ServiceGraph!<CR>
 nnoremenu Workbench.Find\ Files :call <SID>Files()<CR>
endif
function! s:Files() abort
 call fzf#vim#files(s:Root(),{},0)
endfunction
