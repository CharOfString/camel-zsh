# 🐪 Camel ZSH 🐪
## Introduction
`camel-zsh` is a zsh theme that mimics the appearance of OCaml's REPL environment [utop](https://github.com/ocaml-community/utop).
![screenshot](./doc/screenshot.png)

## Installation
ZSH v5.3+ is required.

```bash
$ mkdir -p ~/.camel-zsh/
$ cp src/camel.zsh-theme ~/.camel-zsh/camel.zsh-theme
$ echo 'source ~/.camel-zsh/camel.zsh-theme' >> ~/.zshrc
```

## Shortcuts
| Key | Note |
| --- | --- |
| `Alt-→` / `Alt-←` | Next/previous candidate |
| `Alt-↓` / `Alt-Tab` | Insert selected candidate |

## Configuation
Set these variable, if needed, before you do `source`:

```bash
CAMEL_WELCOME=0          # No welcome bar
CAMEL_GIT=0              # No git info
CAMEL_BAR=0              # No candidate bar
CAMEL_BAR_MAX=500        # Max candidates
CAMEL_BAR_RELEASE=(ssh mosh telnet et autossh sshpass)  # Hide candidate bar when these commands run
CAMEL_REFLOW=1           # Refresh when terminal resized

# Color override
CAMEL_COLOR_LINE=cyan     # All lines
CAMEL_COLOR_TIME=magenta  # Time
CAMEL_COLOR_DIR=yellow    # Directory name
CAMEL_COLOR_INFO=default  # git / status text
CAMEL_COLOR_ERROR=red     # Exit code if not 0 and user name color for root
CAMEL_COLOR_NAME=green    # User name
CAMEL_COLOR_BANNER=yellow # Banner color

# Now source theme
source ~/.camel-zsh/camel.zsh-theme
```

## Limitations
- The completion bar reserves the bottom three lines via the terminal's scroll region. When a full-screen program (e.g., vim, less, htop) runs, it occupies the entire screen; the completion bar automatically restores itself when the next prompt appears after exiting.
- When running commands in `CAMEL_BAR_RELEASE` (defaults: ssh, mosh, telnet, et, autossh, sshpass), the completion bar temporarily yields the entire screen and restores at the next prompt once the command finishes. It triggers if they appear anywhere in the command line (e.g., `cd x && ssh h`, `sudo ssh h`), and aliases will also be expanded.
- Asynchronous callbacks registered by other plugins via `zle -F` (e.g., oh-my-zsh's async git prompt) are wrapped by the theme so that the completion bar is redrawn after they refresh the prompt.
- The completion bar only performs simple prefix matching (command names / file names) and does not parse quotes, variables, etc.; please still use `Tab` for full completion.
- When the terminal is narrowed, most terminals will wrap existing long lines on the screen (including full-width separators) into multiple lines, which zsh is unaware of. The theme calculates the extra wrapped lines and compensates for them to ensure no artifacts are left after redrawing. It assumes the terminal will reflow by default (`CAMEL_REFLOW=1`); it is automatically set to 0 for xterm, rxvt, st, the Linux console, and kitty. Terminals verified against source code or through actual testing: gxde-terminal / deepin-terminal (Konsole-based), VS Code (xterm.js), tmux. If your terminal still leaves artifacts or erases the content above after resizing, you can try toggling the value of `CAMEL_REFLOW`.
- The completion bar is temporarily hidden while the window is being resized, and reappears after a pause of about 0.3 seconds.
- 10 columns of blank space are fixedly reserved on the right side of the completion bar so that it will not wrap when the window is slightly narrowed.
- If you have already defined `TRAPWINCH`, the theme will not overwrite it; in this case, after resizing the terminal, the separator will not be redrawn to the new width until the next command.

## About Utop
This project is inspired by utop; no source code of `utop` was actually used.

## License
The project is licensed under BSD 3-Clause, you may obtain a copy of license [here](./COPYING).
