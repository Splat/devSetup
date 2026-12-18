# devSetup

A one-command bootstrap for a Go-focused terminal development environment, built around tmux. It installs and configures the tooling, then gives each project a ready-made, persistent tmux session.

**What it provides**
- **Environment bootstrap and updates:** `install.sh` installs Homebrew, git, Go, tmux, lf, lazygit, Node, the AI assistants (Claude Code, GitHub Copilot CLI, Codex, opencode, pi), Go tooling (`gopls`, `dlv`), vim-plug and TPM, and links the configs in this repo into place. It is safe to re-run, and `--upgrade` brings installed tools up to date.
- **Windowed tmux sessions:** `dev-session` creates a consistent four-window layout per project: editor with file explorer, a shell with Go test and lazygit panes, a debugger (delve), and an `ai` window with a sidebar listing your worktree tasks (`j`/`k` to move, Enter to show the agent in the right pane or restart a stopped task, `n` new task, `d` end task, `R` resume all stopped tasks; `prefix + A` restores the sidebar if it quit or its width drifted).
- **Parallel agent tasks:** `dev-session --task <name> [claude|copilot|opencode|pi]` gives an agent its own git worktree and tmux window so several can work at once without colliding; `--task-resume` restarts stopped tasks with their remembered agent and `--continue`; `--task-done` cleans up. Task tabs get an idle indicator when the agent goes quiet.
- **Session state management:** sessions persist, so you can detach and come back with everything as you left it. Re-running `dev-session` attaches to an existing session instead of creating a duplicate. Sessions can be listed, switched between, and killed individually or all at once.

**Why use it**
- A new machine or project goes from nothing to a working setup in minutes, with the same layout every time.
- Configs live in version control and are symlinked, so changes apply immediately and stay in sync across machines.
- Several projects can run side by side as named sessions, each rooted in its own directory.

## Quick Start

Clone the repo and run the install script — it handles Homebrew, git, Go, tmux, lf, lazygit, Node, gh, Claude Code, Copilot CLI, Codex, opencode, pi, Go tools, vim-plug, and all config symlinks:

```bash
git clone https://github.com/Splat/devSetup ~/code/devSetup
cd ~/code/devSetup
./install.sh
```

After it completes, reload your shell (`source ~/.zshrc`) and sign in to `claude`, `copilot` (`/login`), `codex` `opencode` (`opencode auth login`) and `pi` (`/login openrouter` for OpenRouter models) on first use, and run `:Copilot setup` once in Vim for inline completion. Vim and tmux plugins are installed automatically.

### Updating an existing install

Pull the latest repo changes and re-run the script. It is safe to re-run: config symlinks and `dev-session` are refreshed, and already-installed tools are skipped.

```bash
cd ~/code/devSetup
git pull
./install.sh            # refresh configs and dev-session only
./install.sh --upgrade  # also upgrade installed tools
```

`--upgrade` additionally:
- runs `brew upgrade` for git, Go, tmux, lf, lazygit, node, Copilot CLI, Codex and opencode when Homebrew manages them, and `pi update` for pi (run `brew update` first for the newest versions)
- runs `claude update` for Claude Code when it was installed outside Homebrew
- skips tools installed some other way (for example Go from go.dev) and tells you to update them manually
- runs `git pull` on TPM
- reinstalls `gopls` and `dlv` at `@latest`
- re-downloads vim-plug

- updates vim plugins (`:PlugUpdate`, which also refreshes vim-go's binaries) and tmux plugins (TPM `update_plugins`)

### Config symlinks

`install.sh` symlinks configs from the repo rather than copying them, so pulling updates takes effect immediately:

| File | Symlinked to |
|---|---|
| `tmux.conf` | `~/.tmux.conf` |
| `.vimrc` | `~/.vimrc` |
| `lfrc` | `~/.config/lf/lfrc` |
| `coc-settings.json` | `~/.vim/coc-settings.json` |

`dev-session.sh` is copied to `~/bin/dev-session` (executable).

Session management:

```bash
dev-session                 # create/attach "dev-<current folder name>"
dev-session myproj          # create/attach "dev-myproj"
dev-session --refresh       # add missing windows to a running session (keeps existing ones);
                            # inside tmux it targets the current session, outside it uses this folder's name
                            # (or pass a name: dev-session --refresh ironwing-pipeline)
dev-session --task fix-login            # new git worktree + window running claude
dev-session --task fix-login opencode   # ...or copilot / opencode / pi
dev-session --task-resume               # reopen all stopped tasks (e.g. after a reboot)
dev-session --task-done fix-login       # remove the worktree and window (branch kept)
dev-session --list          # list tmux sessions
dev-session --kill myproj   # kill "dev-myproj" (no name = current folder's session)
dev-session --kill-all      # kill "dev" and all "dev-*" sessions
```

**Parallel agent tasks:** run `dev-session --task <name> [claude|copilot|opencode|pi]` from any pane (the `shell` tab works well) while the session is running. It creates `.worktrees/<name>` on a new branch `task/<name>` based on the branch you are on, and adds a `t-<name>` window with the agent on the left and, on the right, a shell over lazygit, all in the worktree directory. Each task has its own copy of the files, so several agents can work at once without touching each other or your main checkout. The tab gets the same idle indicator as the other agents. Re-running `--task <name>` for an existing task selects its window, or reopens it with the same agent and resumes its conversation. `--task-done <name>` removes the worktree and window, refusing if it has uncommitted changes; the `task/<name>` branch stays so you can push it and open a PR. `.worktrees/` is added to the repo's `.git/info/exclude` automatically. **GitHub identity per repo:** `gh` and the GitHub MCP server use a token, not your SSH key, so a repo using `git@github.com-personal:` would otherwise call the API as whichever account `gh` has active. Task windows (agent and shell panes) export `GH_TOKEN` from `dev-session-gh-token`, which maps the `origin` remote's SSH host alias to a `gh` account using `~/.config/dev-session/accounts` (`github.com-personal = your-login`, one line per alias). Run `gh auth login` once per account. Remotes with no matching line keep `gh`'s active account. Commit authorship is still your git config. **pi:** `install.sh` installs it and writes a starter `~/.pi/agent/mcp.json` with the GitHub MCP server (deferred tools, token from `GH_TOKEN`) if you have none. **After a reboot/restore:** tmux restores the windows but not the processes; `dev-session` restarts the `ai` sidebar when you re-attach, and `--task-resume` (or `R` in the sidebar) restarts each task's agent with `--continue`. Worktrees don't include untracked files such as `.env`, and parallel tasks share ports and local databases.

---

## Vim Setup

`install.sh` fully automates this — no manual steps needed:

- installs vim-plug and symlinks `.vimrc` (plugins, Go settings, and coc keymaps live there) and `coc-settings.json`
- runs `:PlugInstall` (`:PlugUpdate` with `--upgrade`), which also fetches vim-go's Go binaries
- installs `coc-go` (LSP + autocomplete via gopls)
- installs [copilot.vim](https://github.com/github/copilot.vim) for AI inline suggestions (needs Node, which the installer provides)
- installs `gopls`, `dlv`, and `godoc`, and puts `$GOPATH/bin` on your `PATH`

Neovim users can point `~/.config/nvim/init.vim` at the same `.vimrc`.

**First use:** run `:Copilot setup` in Vim once to sign in (requires a GitHub Copilot subscription). `:Copilot status` shows whether it's active.

**Completion keybindings** (already in `.vimrc`):
- `Tab` / `Shift-Tab` — cycle through coc suggestions
- `Tab` with no coc popup — accept the grey Copilot inline suggestion (otherwise inserts a normal Tab)
- `Enter` — confirm selection
- `Alt-]` / `Alt-[` — next / previous Copilot suggestion; `Ctrl-]` dismisses it
 
### Verify the Setup
Open a Go file (e.g., `vim hello.go`) and test some of the features: 
Go to definition: Place your cursor over a function or type and use the default mapping gd (or run `:GoDef`).
Show documentation: Hover over a symbol and press `K` (or run `:GoDoc`).
Run tests: Use `:GoTest` to run tests for the current package.
Build/Run: Use `:GoBuild` or `:GoRun` to compile and execute your code. 

With this setup, Vim has the basics for Go development: auto-completion, formatting, and debugging support.

### Quick Command Reference (Golang)
- **GoRun**: Executes your current file(s) with go run.
- **GoBuild**: Compiles your package with go build.
- **GoTest**: Runs tests for the current package.
- **GoCoverageToggle**: Toggles the display of test coverage results.
- **GoDef**: Jumps to a symbol or function definition (often mapped to gd in modern setups).
- **GoDoc**: Displays documentation for the identifier under the cursor in a split pane.
- **GoImport**: Manages package imports.
- **GoRename**: Renames the identifier under the cursor across all files in the package.

### GoDoc and Debugging
`godoc` and the Delve debugger (`dlv`) are installed by `install.sh`. Run docs from a project with `godoc -http :8080`. Prefer Delve over GDB.
