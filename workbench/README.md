# MacVim workbench

Run `:PlugInstall` and restart MacVim. Existing native workbench packages take precedence. Install ripgrep, fzf, SQLite, Node.js and Python 3.9+ on PATH. Install the relevant JDK, language servers and database clients separately.

```sh
cd ~/.vim/workbench
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
npm ci --prefix graph-tools --ignore-scripts
.venv/bin/python check.py
.venv/bin/python test_python.py
mkdir -p ~/.local/share/macvim-db
sqlite3 ~/.local/share/macvim-db/sandbox.sqlite 'PRAGMA user_version;'
```

- Space fo: open a project. Cmd-W or `:q` closes the current file; `:qa` exits.
- Cmd-1 through Cmd-9 select numbered buffers. Cmd-P finds files; Cmd-Shift-F searches project text.
- Cmd-L focuses the right-hand AI chat. Space ac toggles it. Enter sends a question with up to five prior turns; `/clear` resets the conversation. Chat does not attach source automatically.
- Cmd-R / F5: run trusted code. Cmd-S interrupts a running job or saves when idle. F6 stops.
- Space ff / fg / fw: find files, text or the current word. gd / gr: definition and references.
- Space sg / sG: render local Java or Python calls in Chrome (focused / full). Press Enter in quickfix to visit a call. Static results can miss dynamic dispatch.
- Space gl / gh / gb: Git history, file history and blame.
- Space db: database explorer. Configure private connections outside this repository.
- Space ai: ask a question or send selected lines after confirmation. Set `let g:workbench_ai = expand('~/.local/bin/ask-ai')` in local settings to use a trusted executable that reads a prompt from stdin and prints a response. Authentication stays outside Vim and Git.
