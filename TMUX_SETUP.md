# tmux Dev Environment

Persistent tmux layout for Go development with vim, AI agent tasks, and a debug window.
Session survives terminal closes and is auto-restored after machine restarts (via tmux-continuum).

## Layout

```
Window 1 — editor
┌───────────────────────────┬──────────────┐
│                           │              │
│   vim .                   │  file tree   │
│   (75%)                   │  lf/nnn/tree │
│                           │  (25%)       │
└───────────────────────────┴──────────────┘

Window 2 — shell
┌────────────────────┬─────────────────────┐
│  go build / run    │                     │
├────────────────────┤      lazygit        │
│  go test -v ./...  │    (full height)    │
└────────────────────┴─────────────────────┘

Window 3 — debug
┌──────────────────────────────────────────┐
│   dlv debug / dlv test                   │
├─────────────────────────┬────────────────┤
│   program output        │   logs / watch │
└─────────────────────────┴────────────────┘

Window 4 — ai (experimental)
┌──────────┬───────────────────────────────┐
│ AI tasks │                               │
│ ▸ alpha  │   shell (placeholder)         │
│   ● work │                               │
│   beta   │                               │
│   ◐ idle │                               │
└──────────┴───────────────────────────────┘
```

The `ai` window's left sidebar lists the worktree tasks created by `dev-session --task` with their agent, state (`● working`, `◐ idle`, `○ stopped`) and a `*` when the worktree has uncommitted changes. Use `j`/`k` or the arrow keys to move and Enter to swap that task's agent into the right pane (the previous one returns to its `t-<name>` window, still running); `r` refreshes. Enter on a `○ stopped` task restarts it, and `R` restarts every stopped task (see "Resuming tasks"). Press `n` to create a task (it asks for a name, then shows a menu: `c` claude (default), `p` copilot, `o` opencode, `i` pi), or `d` to end the selected task after a `y` confirmation (it refuses if the worktree has uncommitted changes, like `--task-done`). Each task's `t-<name>` window has the agent on the left and a shell over lazygit on the right, all in the worktree directory, so it works as a per-task replacement for the `shell` window. If the session was started in a subfolder of a repo, tasks open in the same subfolder of their worktree. While the agent is shown in the `ai` window, the placeholder shell that took its place in the tab is also moved to the worktree. Key hints are shown at the bottom of the sidebar. Typing only echoes in those prompts. The sidebar is `dev-session-sidebar`, installed to `~/bin` by `install.sh`.

## First-time machine setup

### 1. Install tmux (≥ 3.2)

```bash
# macOS
brew install tmux

# Ubuntu / Debian
sudo apt install tmux
```

### 2. Install TPM (tmux plugin manager)

```bash
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

### 3. Install Claude Code CLI

```bash
npm install -g @anthropic-ai/claude-code
```

Authenticate on first run:

```bash
claude
# follow the login prompt
```

Agents run inside task windows (`dev-session --task`); tasks resume their conversation with `claude --continue` (see "Resuming tasks"). Use `/clear` inside Claude to start over.

### 4. Install a file explorer (pick one)

```bash
brew install lf      # recommended — fast, vim keybindings
# or
brew install nnn
```

Then wire `lf` to open files in the vim pane on the left:

```bash
mkdir -p ~/.config/lf
cp lfrc ~/.config/lf/lfrc
```

Pressing Enter on a file in `lf` will now run `:e <file>` in the left pane instead of opening it in place.

### 5. Install GitHub Copilot CLI

```bash
brew install copilot-cli
```

On first launch, authenticate inside the CLI:

```bash
copilot
# then type: /login
```

Requires an active GitHub Copilot subscription. This replaces the deprecated `gh copilot` extension.

Task windows resume with `copilot --continue`, falling back to a fresh `copilot`. Use `/new` inside Copilot to start over.

### 6. Install pi (optional)

`install.sh` installs [pi](https://pi.dev) with npm and writes a starter `~/.pi/agent/mcp.json` (GitHub MCP, `Bearer ${GH_TOKEN}`) if you have none. Sign in to OpenRouter with `/login openrouter` inside pi, then pick DeepSeek, Kimi or Qwen with `Ctrl+L`. Task windows run `pi --continue || pi`.

### 7. Install opencode

```bash
brew install opencode
```

On first launch, authenticate with `opencode auth login`. Task windows run `opencode --continue`, resuming the last session or starting fresh if there is none; use `/new` inside opencode to start over. In tmux, opencode captures the mouse, so hold Option (iTerm2) or Fn (Terminal.app) while dragging to use tmux/terminal selection.

### 8. Install Delve (Go debugger)

```bash
go install github.com/go-delve/delve/cmd/dlv@latest
```

### 9. Copy config files

```bash
cp .tmux.conf ~/.tmux.conf
cp dev-session.sh ~/bin/dev-session   # or anywhere on $PATH: MACOS /usr/local/bin
chmod +x ~/bin/dev-session
```

### 10. Start tmux and install plugins

```bash
tmux
# Inside tmux:
#   prefix + I   (Ctrl-a then Shift-i)
# Wait for TPM to install tmux-resurrect and tmux-continuum, then reload:
#   prefix + r
```


## Daily use

```bash
# Start or re-attach to your session (pass optional project root)
dev-session ~/code/myproject

# From inside an existing tmux session
dev-session   # attaches/switches without nesting

# Kill the session entirely and start fresh
tmux kill-session -t dev && dev-session
```

The session is named `dev`. If it already exists the script just attaches — safe to run repeatedly.

### Parallel agent tasks

```bash
dev-session --task fix-login              # worktree .worktrees/fix-login + window t-fix-login running claude
dev-session --task fix-login opencode     # or copilot / opencode / pi
dev-session --task fix-login              # reopen a stopped task with the same agent, resuming it
dev-session --task-resume                 # reopen every stopped task
dev-session --task-done fix-login         # remove worktree and window (refuses if uncommitted changes)
```

Each task window is the agent (left) plus a shell (right) inside its own git worktree on branch `task/<name>`, based on the branch you ran the command from. Task windows sit after `debug` and get the idle indicator. Review and push the branch from lazygit or a shell, then run `--task-done`.

#### GitHub identity

`gh` and the GitHub MCP server authenticate with a token, not your SSH key. Each task window's agent and shell panes run `dev-session-gh-token`, which reads the `origin` remote's SSH host alias (e.g. `github.com-personal`) and exports that account's token as `GH_TOKEN`, using the map in `~/.config/dev-session/accounts`:

```
github.com-personal = Splat
github.com-work     = rdonah204_comcast
```

Run `gh auth login` once for each account. A remote with no matching line keeps `gh`'s active account. Commits are still authored by git config; don't let agents change it.

#### Resuming tasks

Each agent's `--continue` resumes the latest conversation *in its working directory*, and every task has its own worktree, so each task resumes its own conversation. The agent a task was created with is remembered in `<repo>/.git/dev-session-tasks/<name>.agent`, so `--task <name>` (no agent), Enter on a stopped task in the sidebar, or `--task-resume` / `R` (all stopped tasks at once) restart it with the right agent. Passing an agent explicitly replaces the remembered one. After a reboot, tmux-continuum restores the windows but not their processes: re-attaching with `dev-session` restarts the `ai` sidebar, and `--task-resume` / `R` restarts the agent in any task window that is only a shell. Work should go through a task: there are no longer repo-root agent tabs.

## Session persistence

`tmux-continuum` saves session state every 5 minutes and restores it automatically when the tmux server starts. After a reboot:

```bash
tmux        # sessions restore automatically
# or just:
dev-session
```

To manually save/restore:

```
prefix + Ctrl-s   → save now
prefix + Ctrl-r   → restore manually
```

## Key bindings (prefix = Ctrl-a)
What follows is a list of key bindings. The prefix key is `Ctrl-a` (set in `.tmux.conf`) for my defaults, so for example `prefix + h` means `Ctrl-a then h`. If you adjust the prefix key, just replace `prefix` with your chosen key in the list below.

### Pane navigation

| Keys | Action |
|------|--------|
| `prefix + \|` | Split vertical |
| `prefix + -` | Split horizontal |
| `prefix + h/j/k/l` | Move between panes |
| `prefix + H/J/K/L` | Resize panes |
| `Ctrl-h/j/k/l` | Move panes (vim-aware, no prefix needed) |
| `prefix + Enter` | Enter copy mode |
| `v` (copy mode) | Begin selection |
| `y` (copy mode) | Yank to system clipboard |
| `prefix + I` | Install TPM plugins |
| `prefix + Ctrl-s` | Save session |
| `prefix + Ctrl-r` | Restore session |

### Window navigation

Windows are numbered from 1. Jump directly by number or cycle with next/prev. The status bar at the bottom also accepts mouse clicks (`mouse on` is set).

**Idle indicator:** the task (`t-<name>`) tabs turn yellow with a `●` after 20 seconds without output, meaning the agent has finished or is waiting on you. The flag clears when you visit the tab. Change the delay by setting `DEV_SESSION_IDLE_SECS` before running `dev-session`. It is based on silence, so a long quiet tool call can trigger it too.

| Keys | Action |
|------|--------|
| `prefix + n` | Next window |
| `prefix + p` | Previous window |
| `prefix + 1`–`4` | Jump directly to window by number |
| `prefix + w` | Visual window list (navigate with j/k + Enter) |
| `prefix + A` | Restart the `ai` window's task sidebar if it quit, and reset its width (same as `dev-session --reset-ai`) |

## vim integration

Add [vim-tmux-navigator](https://github.com/christoomey/vim-tmux-navigator) to get seamless `Ctrl-h/j/k/l` movement across vim splits and tmux panes without prefix:

```vim
" vim-plug
Plug 'christoomey/vim-tmux-navigator'
```

The `.tmux.conf` already contains the matching smart-detection block.
