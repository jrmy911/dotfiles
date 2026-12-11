# Keybindings (terminal-agnostic reference)

Source of truth: `keys.lua`. Use this table when porting to another client (e.g. Rex).
**Leader = Ctrl+Space** — press, release, then the key (1s timeout).

## Panes
| Keys | Action |
|---|---|
| Leader `\` or `\|` | Split right |
| Leader `-` | Split down |
| Ctrl+h/j/k/l | Focus pane (passes through to nvim splits) |
| Alt+h/j/k/l | Resize pane (passes through to nvim splits) |
| Leader h/j/k/l | Focus pane (plain) |
| Leader `r` → h/j/k/l, Esc | Resize mode |
| Leader `z` | Zoom pane |
| Leader `x` | Close pane |
| Leader `q` | Pick pane by label |
| Leader `{` | Swap pane |
| Leader `!` | Move pane to new tab |

## Tabs
| Keys | Action |
|---|---|
| Leader `c` | New tab |
| Leader `n` / `p` | Next / previous tab |
| Leader `1`–`9` | Go to tab N |
| Leader `w` | Tab navigator |
| Leader `,` | Rename tab |
| Leader `&` | Close tab |

## Workspaces (sessions)
| Keys | Action |
|---|---|
| Leader `s` | Switch workspace (fuzzy) |
| Leader `S` | New workspace |
| Leader `$` | Rename workspace |
| Leader `(` / `)` | Previous / next workspace |

## Copy & scroll
| Keys | Action |
|---|---|
| Leader `[` | Copy mode (vim keys: v, y, /, Esc) |
| Ctrl+Shift+C / V | Copy / paste |
| Ctrl+Shift+F | Search scrollback |
| Shift+PageUp/PageDown | Scroll |
| Right-click | Copy selection, or paste if none |

## General
| Keys | Action |
|---|---|
| Leader Ctrl+Space | Send literal Ctrl+Space |
| Ctrl+= / - / 0 | Font size up / down / reset |
| Ctrl+Shift+P | Command palette |
| Leader `R` | Reload config |
| Leader `?` | Debug overlay |

Nvim integration depends on smart-splits.nvim setting the `IS_NVIM` user var.
A new client needs an equivalent "if the pane runs nvim, forward the key" hook, or Ctrl/Alt+hjkl must move to a leader-only scheme.
