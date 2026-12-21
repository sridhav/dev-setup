# Keys cheat sheet

Every key in this setup, in one place: **Neovim**, then **tmux**, then **Ghostty** at the bottom.
`<leader>k` opens this sheet (`Ctrl-d` / `Ctrl-u` scroll it, `/` searches it). `q` or `Esc` closes it.

`<leader>` = Space. Press Space and wait: which-key shows what comes next.
`<leader>fk` searches every Neovim keymap. `<leader>?` lists keys for this buffer.

## Modes

Mode is shown bottom-left. When lost, press `Esc` (twice if needed) to get back to Normal.

| Mode | Get in | For |
|---|---|---|
| Normal | `Esc` | Moving and commands (the default) |
| Insert | `i` `a` before/after cursor, `I` `A` line start/end, `o` `O` new line below/above | Typing text |
| Visual | `v` chars, `V` lines, `Ctrl-v` block/column | Select, then `d` `y` `>` `gc` … |
| Command | `:` (commands), `/` `?` (search down/up) | `:w` save, `:q` quit, `:%s/a/b/g` replace |
| Replace | `R` (overtype), `r` + key (one char) | Overwriting text |
| Terminal | `:terminal` | A shell inside Neovim; `Esc Esc` leaves it |

Commands are verb + object: `d` delete, `c` change, `y` copy + `w` word, `iw` inner word, `i"` inside quotes, `ap` paragraph. So `ciw` = change word, `yap` = copy paragraph. `.` repeats.

## Moving around

| Key | Does |
|---|---|
| `s` + 2 chars + label | Jump anywhere on screen (flash) |
| `Ctrl-s` while in `/` search | Toggle flash labels on the matches (outside tmux only: there `Ctrl-s` is the prefix) |
| `Ctrl-h/j/k/l` | Move between splits, the file tree and tmux panes |
| `Ctrl-\` | Back to previous split/pane |
| `Ctrl-d` / `Ctrl-u` | Half page down / up |
| `gg` / `G` | Top / bottom of file |
| `%` | Jump to matching bracket |
| `*` | Search word under cursor |
| `Esc` | Clear search highlight |
| `Ctrl-o` / `Ctrl-i` | Jump back / forward (after gd, search, etc.) |
| `]]` / `[[` | Next / previous use of the word under the cursor |
| `]t` / `[t` | Next / previous TODO / FIXME comment |

## Scrolling (Neovim)

| Key | Does |
|---|---|
| `Ctrl-d` / `Ctrl-u` | Half page down / up |
| `Ctrl-f` / `Ctrl-b` | Full page down / up (also scrolls completion docs) |
| `Ctrl-e` / `Ctrl-y` | One line down / up, cursor stays |
| `zz` / `zt` / `zb` | Put cursor line mid / top / bottom of screen |
| `42G` or `:42` | Go to line 42 |
| Mouse wheel | Scrolls too |

## Files and search (snacks picker)

Searches start at the **project root** (the language server's root, else the nearest `.git`), even if Neovim was opened in a subfolder. The capital-letter versions search from the current directory instead.

| Key | Does |
|---|---|
| `Ctrl-p` or `<leader>ff` | Find file (`<leader>fF` = current directory) |
| `<leader>fg` | Grep the project (`<leader>fG` = current directory) |
| `<leader>fw` | Grep word under cursor (or the selection) |
| `<leader>fr` | Recent files |
| `<leader>fb` | Open buffers |
| `<leader>/` | Fuzzy search this file |
| `<leader>ft` | TODO / FIXME comments |
| `<leader>fd` | Problems (diagnostics) list |
| `<leader>fu` | Undo history (with diffs) |
| `<leader>fc` | Neovim config files |
| `<leader>fh` | Search Neovim help |
| `<leader>fk` | Search all keymaps |
| `<leader>fR` | Reopen the last picker |
| in picker: `Ctrl-j/k`, `Enter`, `Esc Esc` | Move, open, close (after one `Esc`, `?` lists every picker key) |

## Search and replace (grug-far)

| Key | Does |
|---|---|
| `<leader>sr` | Search and replace across the project, live preview (starts filtered to this file type) |
| in grug-far: `<localleader>r` | Replace all (`\r`; `g?` shows all keys, `q` closes) |

## Buffers and windows

Open files show as tabs along the top once there are two or more; the open one is raised and underlined. At most **8** stay open: opening a 9th closes the one used least recently (never a pinned one, one with unsaved changes, or one showing in a split). `<leader>bp` pins a file to keep it. When the tabs don't fit, the bar shows `◀ N` / `N ▶` (how many are hidden that side); click one to scroll a tab that way.

| Key | Does |
|---|---|
| `]b` / `[b` | Next / previous buffer |
| `]B` / `[B` | Move buffer tab right / left |
| `<leader>bb` | Previous buffer (toggle between two) |
| `<leader>bd` | Close buffer (keeps the window) |
| `<leader>bo` | Close all other buffers |
| `<leader>bp` / `<leader>bP` | Pin buffer / close every unpinned one |
| `<leader>-` / `<leader>\|` | Split below / right |
| `Ctrl-/` | Toggle terminal (`Ctrl-/` again hides it) |
| in terminal: `Esc Esc` / `i` | Stop typing to scroll and copy (bar shows SCROLL) / type again |
| `<leader>Q` | Quit everything |
| `q` | Closes help, quickfix, `:checkhealth` and other helper windows |

## File tree (snacks explorer)

It's a picker. To search it, press `/` (or `i`) to jump to its search box, type, pick with `Ctrl-j` / `Ctrl-k`, `Enter` to open; `Esc` goes back to the tree. Don't just start typing in the tree: its letters are commands (`d` deletes, `r` renames).

| Key | Does |
|---|---|
| `Ctrl-n` | **Code ↔ tree:** jump to the tree (opens it if closed); from the tree or its search box, back to the code |
| in tree: `q` | Hide the tree |
| `<leader>e` | Reveal current file in tree |
| in tree: `Enter` or `l` / `h` | Open file or folder / close folder |
| in tree: `Backspace` / `.` | Go up a directory / make this folder the root |
| in tree: `Z` | Close every folder |
| in tree: `a` / `d` / `r` | Add (end with `/` for a folder) / delete (to trash) / rename |
| in tree: `Tab` then `m` / `c` | Mark files, then move / copy them into the folder under the cursor |
| in tree: `y` then `p` | Copy file(s), then paste into the folder under the cursor |
| in tree: `H` / `I` | Show / hide dotfiles / gitignored files |
| in tree: `P` | Preview file |
| in tree: `o` | Open with the system app |
| in tree: `]g` / `[g`, `]d` / `[d` | Next / previous git change, diagnostic |
| in tree: `?` | All tree keys |

## Code (LSP)

| Key | Does |
|---|---|
| `K` | Docs for symbol under cursor |
| `gd` / `gD` | Go to definition / declaration |
| `gr` | References |
| `gI` | Go to implementation |
| `<leader>ca` or `gra` | **Fixes / code actions** |
| `<leader>rn` | Rename symbol everywhere |
| `<leader>f` | Format file (also runs on save) |
| `<leader>tf` / `<leader>tF` | Toggle format on save (everywhere / this buffer) |
| `<leader>ds` / `<leader>ws` | Symbols in file / workspace |
| `<leader>th` | Toggle inlay hints (parameter names, types) |
| `Ctrl-f` / `Ctrl-b` | Scroll the hover docs popup |

## Errors and warnings

| Key | Does |
|---|---|
| `]d` / `[d` | Next / previous problem |
| `]e` / `[e` | Next / previous **error** only |
| `]w` / `[w` | Next / previous **warning** only |
| `Ctrl-w d` | Show full message (instant) |
| `<leader>d` | Same, after a short pause |
| `<leader>xx` | All problems in project (Trouble) |
| `<leader>xX` | All problems in this file |
| `<leader>xt` | All TODO / FIXME comments (Trouble) |
| `<leader>xs` | Symbols outline of this file (Trouble) |
| `<leader>xl` | Definitions / references of the symbol under cursor (Trouble) |
| `<leader>xq` / `<leader>xL` | Quickfix / location list (Trouble) |
| `<leader>q` | This file's problems into the location list |
| `<leader>td` | Toggle diagnostics on / off |
| `:LintInfo` | Which linters run here |

## Git

| Key | Does |
|---|---|
| `<leader>gg` | LazyGit |
| `<leader>gf` | LazyGit for the repo this file is in (when it's not the cwd's repo) |
| `<leader>gl` | Commits touching this file |
| `<leader>gB` | Open this line (or selection) on GitHub |
| `]c` / `[c` | Next / previous change |
| `<leader>hp` | Preview change |
| `<leader>hs` / `<leader>hr` | Stage / reset change (works on a selection too) |
| `<leader>hb` | Blame this line |
| `<leader>tb` | Toggle inline blame |
| `<leader>hd` | Diff file against index |

## Editing essentials

| Key | Does |
|---|---|
| `ciw` / `ci"` / `ci(` | Change word / inside quotes / inside parens |
| `dap` / `yap` | Delete / copy paragraph |
| `.` | Repeat last change |
| `u` / `Ctrl-r` | Undo / redo (undo survives restarts; `,` `.` `;` in insert mode are undo points) |
| `<leader>u` | Undo *tree* — browse branches the plain undo hides |
| `cs"'` / `ds(` | Change "quotes"→'quotes' / delete surrounding parens |
| `ysiw)` | Wrap the word in ( ) — `ys` + motion + char |
| `gs)` / `gS)` (visual) | Wrap the selection / whole lines |
| `gcc` / `gc` + motion | Toggle comment line / range |
| `gco` / `gcO` | Add a comment line below / above |
| `<leader>a` | Select the whole file (then `y` copies it, `d` deletes it) |
| `>` / `<` (visual) | Indent / unindent selection (stays selected, press again) |
| `Alt-j` / `Alt-k` | Move line or selection down / up (Mac: left Option) |
| `qa` ... `q`, then `@a` | Record macro into a, replay it |
| `:%s/old/new/g` | Replace in file (live preview) |

## Select by syntax (treesitter)

| Key | Does |
|---|---|
| `vif` / `vaf` | Select inside / around a function |
| `vic` / `vac` | The same for a class |
| `via` / `vaa` | An argument |
| `]f` / `[f` | Jump to next / previous function |

Works with any operator, not just `v`: `daf` deletes a function, `yaf` copies one.

## Folding and context

Code folds by syntax. Everything starts open. The enclosing function's signature stays pinned at the top while you scroll its body.

| Key | Does |
|---|---|
| `za` | Toggle fold under cursor |
| `zc` / `zo` | Close / open fold |
| `zM` / `zR` | Close / open every fold |
| `<leader>tc` | Toggle the pinned signature (treesitter context) |

## Debugging (nvim-dap)

Go (delve), Python (debugpy) and JS/TS (js-debug-adapter). The panels open when a session starts and close when it ends.

| Key | Does |
|---|---|
| `<leader>Db` | Toggle breakpoint (`<leader>DB` = with a condition) |
| `<leader>Dc` | Start / continue |
| `<leader>DO` / `<leader>Di` / `<leader>Do` | Step over / into / out |
| `<leader>DC` | Run to cursor |
| `<leader>De` | Evaluate expression (or the selection) |
| `<leader>Du` | Toggle debugger panels |
| `<leader>Dr` | Toggle REPL |
| `<leader>Dl` / `<leader>Dp` / `<leader>Dt` | Run last / pause / stop |
| `<leader>Dg` | Debug the Go test under cursor |
| `<leader>Dm` / `<leader>Dk` | Debug the Python test method / class under cursor |

## Markdown

`.md` files open as plain source. **`<leader>mp` opens a GitHub-style viewer in your browser**: live as you type, scrolls with you, follows light/dark. `<leader>mp` again closes it.

| Key | Does |
|---|---|
| `<leader>tm` | Quick in-editor render (on / off) |
| `<leader>mp` | Browser viewer (on / off) |
| `gd` | Follow a link to that file or heading (marksman) |
| `<leader>ds` | Jump to a heading (outline) |
| `<leader>rn` | Rename heading and update links to it |

## Toggles and messages

| Key | Does |
|---|---|
| `<leader>tw` / `<leader>ts` | Toggle line wrap / spell check |
| `<leader>ti` | Toggle indent guides |
| `<leader>tp` | Toggle motion hints (precognition: where `w` `b` `e` `$` `{` `}` would jump) |
| `<leader>tv` | Fading of inactive windows on / off (vimade) |
| `<leader>nn` | Notification history |
| `<leader>nl` / `<leader>nh` | Last message / all messages |
| `<leader>nd` | Dismiss all pop-ups |
| `Shift-Enter` (in `:`) | Send the command's output to a split |

Markdown and commit messages wrap and spell check by themselves. Files reopen where the cursor was last time.

## Sessions

| Key | Does |
|---|---|
| `<leader>Ss` | Restore this directory's session (also `s` on the start screen) |
| `<leader>Sl` | Restore last session |
| `<leader>SS` | Pick a session |
| `<leader>Sd` | Don't save a session for this run |

## Housekeeping

| Command | Does |
|---|---|
| `:Lazy` or `<leader>l` | Plugins: update, check, profile |
| `:Mason` | Installed LSPs, linters, formatters |
| `:ConformInfo` | Formatter for this file |
| `:checkhealth` | Diagnose problems |

## tmux

Prefix is **`Ctrl-s`**: press it, let go, then the key. The mouse works for everything (click panes, drag borders, wheel to scroll).

The bar at the top has no tabs. Left: the window you're in and its active pane, e.g. `2 dev-setup ›  nvim` (in its project's colour), then `3/6 · 2 sessions` (window 3 of 6, sessions open), then only when there's something to say: `󰂞 2 waiting` (windows that rang: Claude finished or is asking) and `󰘓 hidden: nvim` (panes this window hid with `Ctrl-s h`). Right: `HIDE …` while `Ctrl-s h` waits for its letter, the folder and its git branch, and the session number (red while the prefix is held). To see everything that's open, use `Ctrl-s w`.

| Key | Does |
|---|---|
| `nvim` (in tmux) | **Workspace:** editor left, the agent (Claude, or OpenCode after `make agent-opencode`) top right, shell bottom right. New windows stay a plain shell until you type `nvim`. **Colour tags:** each project gets its own theme colour, shown as a chip with the window number in the bar, the `Ctrl-s w` tree and the list below, and its windows share it. Typing `nvim` in a folder that's already open lists every window on it with its branch: `↑/↓` (or `j/k`) to move, `Enter` to jump there or pick "New workspace here", `Esc` to cancel. Quitting nvim leaves Claude and the shell running; `Ctrl-s &` closes the whole window |
| `Ctrl-s a` | Hide / show the agent + shell column |
| `Ctrl-s h` then `n` / `c` / `t` | Hide / show just neovim / the agent / the terminal (it keeps running, shrunk to a sliver; the others take the room). Same keys again bring it back; so does its pop key |
| `Ctrl-s e` | Back to the editor; quit nvim? this reopens it |
| `Ctrl-s i` / `Ctrl-s t` | Pop up the agent / the shell and jump in; same key goes back (and re-hides). Exited or closed it? The same key brings it back |
| `Ctrl-s u` | Swap this window's agent between Claude and OpenCode, in the same pane; the running one is stopped. Asks: `y` reopens this window's earlier session of the other agent, `f` starts a fresh one, `n` cancels |
| `Ctrl-s w` | **What's open:** every session and window as a tree with a live preview. Each row: project colour chip, what runs where, git branch, folder (shortened from the front when long), pane count, last used, and `needs you` when an agent rang. `j`/`k` or arrows move, `Enter` opens, `x` closes, `/` searches |
| `Ctrl-s s` | Same tree, sessions folded |
| `Ctrl-s c` | New window, same directory |
| `Ctrl-s n` / `p` / `1-9` | Next / previous / numbered window (numbered from 1) |
| `Ctrl-s o` | sesh: open a session or project folder (type to filter, `Enter` opens, `Ctrl-x` kills/forgets, `#` + digit jumps). A folder opened here gets a session named after its git repo |
| `Ctrl-s L` | Back to the previous session |
| `Alt-s` (shell) | sesh picker from the shell, also outside tmux |
| `z <name>` (shell) | Jump to a folder you've visited before (zoxide) |
| `Ctrl-s ,` | Rename window |
| `Ctrl-s %` / `"` | Split side by side / top and bottom |
| `Ctrl-s arrows` | Split, new pane in the arrow's direction, same directory |
| `Ctrl-h/j/k/l` | Move between panes (and Neovim splits), no prefix |
| (active pane) | The pane you're in looks normal; the others look dull (a shade darker background, faint text; Neovim does the same). Its title chip, on the right of its top edge, is in its project's colour, and the bar names it (`2 dev-setup ›  nvim`). Borders are faint grey single lines |
| `Ctrl-s z` | Zoom pane full screen (again to restore) |
| `Ctrl-s x` / `&` | Close pane / window (asks first) |
| `Ctrl-s d` | Detach (session keeps running; `tmux attach` to return) |
| `Ctrl-s m` | **Mouse lock:** turn the mouse off in every tmux session and every Neovim; again turns it back on. The bar shows `MOUSE OFF` while locked |
| `Ctrl-s r` | Reload tmux config |
| `Ctrl-s ?` | List every tmux key |

**Scrolling back through output (copy mode):** vi keys, like Neovim. 50,000 lines of history per pane, and a thin scrollbar on the right while scrolled back.

| Key | Does |
|---|---|
| Mouse wheel | Scroll up (enters copy mode; scroll to bottom to leave) |
| `Ctrl-s [` | Enter copy mode (`Ctrl-s PageUp` = enter and page up) |
| `Ctrl-u` / `Ctrl-d` | Half page up / down |
| `k` / `j`, `Ctrl-b` / `Ctrl-f` | Line / full page |
| `g` / `G` | Top / bottom of history |
| `/` / `?` then `n` / `N` | Search down / up, next / previous match |
| `v`, move, `y` | Select and copy (goes to the system clipboard) |
| `q` or `Esc` | Leave copy mode |

## Ghostty

Mac and Linux differ: on Linux, `Cmd` becomes `Ctrl+Shift`, and `Cmd+Shift` becomes `Ctrl+Shift+Alt`.

| Mac | Linux | Does |
|---|---|---|
| `Cmd-t` | `Ctrl+Shift+t` | New tab |
| `Cmd-Shift-←` / `→` | `Ctrl+Shift+Alt+←` / `→` | Previous / next tab |
| `Cmd-w` | `Ctrl+Shift+w` | Close tab / split |
| `Cmd-d` | `Ctrl+Shift+d` | Split right |
| `Cmd-Shift-d` | `Ctrl+Shift+Alt+d` | Split down |
| `Cmd-Alt-arrows` | `Ctrl+Alt+arrows` | Move between splits |
| `Cmd-Shift-e` | `Ctrl+Shift+Alt+e` | Equalize splits |
| `Cmd-Shift-f` | `Ctrl+Shift+Alt+f` | Zoom split |
| `Cmd-+` / `-` / `0` | `Ctrl-+` / `-` / `0` | Font bigger / smaller / reset |
| `` Ctrl-` `` | `` Ctrl-` `` | Quick terminal drop-down (global) |
| `Cmd-k` | `Ctrl+Shift+k` | sesh session picker (same as `Ctrl-s o`; inside tmux only) |
| `Cmd-Shift-,` | `Ctrl+Shift+,` | Reload Ghostty config |
| `Cmd-c` / `Cmd-v` | `Ctrl+Shift+c` / `v` | Copy / paste (selecting text also copies) |
| Trackpad / wheel | Wheel | Scroll output (25 MB history) |
