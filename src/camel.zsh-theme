# Copyright (c) 2026, CharOfString
# SPDX-License-Identifier: BSD-3-Clause

[[ -o interactive ]] || return 0

zmodload zsh/datetime 2>/dev/null
autoload -Uz add-zsh-hook add-zle-hook-widget vcs_info

: ${CAMEL_COLOR_LINE:=cyan}
: ${CAMEL_COLOR_TIME:=magenta}
: ${CAMEL_COLOR_DIR:=yellow}
: ${CAMEL_COLOR_INFO:=default}
: ${CAMEL_COLOR_ERROR:=red}
: ${CAMEL_COLOR_NAME:=green}
: ${CAMEL_COLOR_BANNER:=yellow}
: ${CAMEL_WELCOME:=1}
: ${CAMEL_GIT:=1}
: ${CAMEL_BAR:=1}
: ${CAMEL_BAR_MAX:=500}
if (( ! ${+CAMEL_REFLOW} )); then
  if [[ -n $XTERM_VERSION$KITTY_WINDOW_ID || $TERM == (linux|rxvt*|st|st-*|xterm-kitty) ]]; then
    CAMEL_REFLOW=0
  else
    CAMEL_REFLOW=1
  fi
fi
(( ${+CAMEL_BAR_RELEASE} )) ||
  typeset -ga CAMEL_BAR_RELEASE=(ssh mosh telnet et autossh sshpass)

typeset -gi _camel_status=0
typeset -g  _camel_time= _camel_header=
typeset -gi _camel_header_w=0

_camel_build_header() {
  emulate -L zsh
  local L=$CAMEL_COLOR_LINE
  local dir=${(%):-%1~}
  local lplain="─( $_camel_time )─< $dir >"
  local lstyle="%F{$L}─( %B%F{$CAMEL_COLOR_TIME}$_camel_time%b%F{$L} )─< %B%F{$CAMEL_COLOR_DIR}${dir//\%/%%}%b%F{$L} >"

  local rplain= rstyle=
  if (( CAMEL_GIT )) && [[ -n $vcs_info_msg_0_ ]]; then
    rplain+="[ git: $vcs_info_msg_0_ ]─"
    rstyle+="%F{$L}[ %B%F{$CAMEL_COLOR_INFO}git: ${vcs_info_msg_0_//\%/%%}%b%F{$L} ]─"
  fi
  local sc=$CAMEL_COLOR_INFO
  (( _camel_status )) && sc=$CAMEL_COLOR_ERROR
  rplain+="{ status: $_camel_status }─"
  rstyle+="%F{$L}{ %B%F{$sc}status: $_camel_status%b%F{$L} }─"

  local -i fill=$(( COLUMNS - ${(m)#lplain} - ${(m)#rplain} ))
  if (( fill < 1 )); then
    rplain= rstyle=
    fill=$(( COLUMNS - ${(m)#lplain} ))
  fi
  (( fill < 0 )) && fill=0
  _camel_header="$lstyle%F{$L}${(l:fill::─:)}$rstyle%f"
  _camel_header_w=$(( ${(m)#lplain} + fill + ${(m)#rplain} ))
}

_camel_set_prompt() {
  local name="%(!.%F{$CAMEL_COLOR_ERROR}.%F{$CAMEL_COLOR_NAME})%n%f"
  PROMPT="$_camel_header"$'\n'"$name %(!.#.$) "
  RPROMPT=
}

_camel_precmd_status() {
  _camel_status=$?
}

_camel_precmd_prompt() {
  _camel_time=$(strftime '%H:%M:%S' $EPOCHSECONDS)
  if (( CAMEL_GIT )); then
    vcs_info camel
  else
    vcs_info_msg_0_=
  fi
  _camel_build_header
  _camel_set_prompt
}

zstyle ':vcs_info:*:camel:*' enable git
zstyle ':vcs_info:*:camel:*' formats '%b'
zstyle ':vcs_info:*:camel:*' actionformats '%b|%a'

precmd_functions=(_camel_precmd_status ${precmd_functions:#_camel_precmd_status})
add-zsh-hook precmd  _camel_precmd_prompt

if (( ! $+functions[TRAPWINCH] )); then
  TRAPWINCH() {
    local -i old=$_camel_header_w
    _camel_build_header
    _camel_set_prompt
    if zle; then
      local -i up=0 w
      if (( CAMEL_REFLOW )); then
        (( old > COLUMNS )) && (( up += (old - 1) / COLUMNS ))
        if [[ $TERM_PROGRAM == vscode ]]; then
          local -i gone=$(( _camel_bar_lines - LINES )) k
          (( gone < 0 )) && gone=0
          for (( k = 1; k <= 3 - gone; k++ )); do
            w=${_camel_bar_drawn[k]:-0}
            (( w > COLUMNS )) && (( up += (w - 1) / COLUMNS ))
          done
        fi
      fi
      (( up )) && print -rn -- $'\e7\e[r\e8\e['"$up"'T' > $TTY
      zle reset-prompt
      zle -R
      (( CAMEL_BAR )) && _camel_bar_resized
    fi
  }
fi

_camel_welcome() {
  emulate -L zsh
  local L=$CAMEL_COLOR_LINE
  local distro= line f
  for f in /etc/os-release /usr/lib/os-release; do
    [[ -r $f ]] || continue
    for line in "${(@f)$(<$f)}"; do
      case $line in
        PRETTY_NAME=*) distro=${(Q)line#*=}; break ;;
        NAME=*)        [[ -z $distro ]] && distro=${(Q)line#*=} ;;
      esac
    done
    break
  done
  local kernel=$(uname -r 2>/dev/null)
  local -a parts=( $distro $kernel )
  local using=${(j: :)parts}
  : ${using:=$OSTYPE}
  local msg="Welcome to $HOST (using $using)"
  local -i w=$(( ${(m)#msg} + 2 ))
  local -i pad=$(( (COLUMNS - w - 2) / 2 ))
  (( pad < 0 )) && pad=0
  local -i right=$(( COLUMNS - pad - w - 2 ))
  (( right < 0 )) && right=0
  local sp=${(l:pad:: :)}
  print -P -- "%F{$L}${(l:pad::─:)}┬${(l:w::─:)}┬${(l:right::─:)}%f"
  print -P -- "$sp%F{$L}│ %F{$CAMEL_COLOR_BANNER}${msg//\%/%%}%F{$L} │%f"
  print -P -- "$sp%F{$L}└${(l:w::─:)}┘%f"
  print
  print -P -- "Type %F{$CAMEL_COLOR_DIR}camel-help%f for help about using camel-zsh."
  _camel_last_login
  print
}

_camel_last_login() {
  emulate -L zsh
  setopt extendedglob
  local -a out
  if (( $+commands[lastlog2] )); then
    out=( "${(@f)$(lastlog2 -u $USER 2>/dev/null)}" )
  elif (( $+commands[lastlog] )); then
    out=( "${(@f)$(lastlog -u $USER 2>/dev/null)}" )
  fi
  (( $#out >= 2 )) && [[ $out[1] == Username*Port*From*Latest* ]] || return 0
  local hdr=$out[1] row=$out[2]
  local -i pp=$(( ${#${hdr%%Port*}} + 1 )) pf=$(( ${#${hdr%%From*}} + 1 )) pl=$(( ${#${hdr%%Latest*}} + 1 ))
  local port=${row[pp,pf-1]} from=${row[pf,pl-1]} when=${row[pl,-1]}
  port=${${port##[[:space:]]#}%%[[:space:]]#}
  from=${${from##[[:space:]]#}%%[[:space:]]#}
  when=${${when##[[:space:]]#}%%[[:space:]]#}
  [[ -z $when || $when == *Never* ]] && return 0
  when=${when/ [+-][0-9][0-9][0-9][0-9]/}
  local text="Last login: %F{$CAMEL_COLOR_TIME}${when//\%/%%}%f"
  [[ -n $port ]] && text+=" on %F{$CAMEL_COLOR_DIR}${port//\%/%%}%f"
  [[ -n $from ]] && text+=" from ${from//\%/%%}"
  print -P -- "$text"
}

camel-help() {
  emulate -L zsh
  print -P -- "%F{$CAMEL_COLOR_LINE}camel-zsh%f -- a utop-flavoured prompt"
  print
  print -- "Completion bar keys:"
  print -- "  Alt-Right / Alt-Left   select next / previous candidate"
  print -- "  Alt-Down  / Alt-Tab    insert the selected candidate"
  print
  print -- "Options (set before sourcing camel.zsh-theme):"
  print -- "  CAMEL_WELCOME=0        hide the welcome box"
  print -- "  CAMEL_GIT=0            hide the git branch"
  print -- "  CAMEL_BAR=0            hide the completion bar"
  print -- "  CAMEL_BAR_RELEASE=(..) commands that get the whole screen (ssh, ...)"
  print -- "  CAMEL_COLOR_LINE / _TIME / _DIR / _INFO / _ERROR / _NAME / _BANNER"
}

typeset -ga _camel_bar_items _camel_bar_repl _camel_bar_all _camel_bar_idle
typeset -ga _camel_bar_drawn
typeset -gi _camel_bar_sel=0 _camel_bar_off=0 _camel_bar_wlen=0
typeset -gi _camel_bar_rows=0 _camel_bar_lines=0 _camel_bar_cols=0
typeset -g  _camel_bar_key=$'\0' _camel_bar_allkey=

_camel_bar_commands() {
  local key="$#commands $#builtins $#aliases $#functions"
  [[ $key == $_camel_bar_allkey ]] && return
  _camel_bar_allkey=$key
  local -a list
  list=( ${(k)commands} ${(k)builtins} ${(k)aliases} ${(k)functions} ${(k)reswords} )
  _camel_bar_all=( ${(ou)list:#_*} )
  list=( ${(M)_camel_bar_all:#[a-zA-Z]*} )
  _camel_bar_idle=( ${list:#*[^a-zA-Z0-9._+-]*} )
}

_camel_bar_collect() {
  emulate -L zsh
  setopt extendedglob
  _camel_bar_items=() _camel_bar_repl=()

  local word=${LBUFFER##*[[:space:]\;\|\&\(\)\<\>]}
  _camel_bar_wlen=$#word
  [[ $word == *[\'\"\\\$\`\*\?\[]* ]] && return

  local before=${LBUFFER[1,$(( $#LBUFFER - $#word ))]}
  local trimmed=${before%%[[:space:]]#}
  local -a list

  if [[ $word != */* ]] &&
     [[ -z $trimmed || $trimmed == *[\;\|\&\(\{\`] ||
        $trimmed == (*[[:space:]\;\|\&\(]|)(sudo|doas|exec|command|nohup|time|env) ]]; then
    if [[ $word == _* ]]; then
      list=( ${(k)functions} ${(k)commands} )
      list=( ${(ou)${(M)list:#$word*}} )
    else
      _camel_bar_commands
      if [[ -z $word ]]; then
        list=( $_camel_bar_idle )
      else
        list=( ${(M)_camel_bar_all:#$word*} )
      fi
    fi
    list=( ${list[1,CAMEL_BAR_MAX]} )
    _camel_bar_items=( $list )
    local c
    for c in $list; do _camel_bar_repl+=( "${(q)c} " ); done
  else
    local dir= base=$word
    if [[ $word == */* ]]; then
      dir=${word%/*}/
      base=${word##*/}
    fi
    local edir=$dir
    [[ $edir == '~/'* ]] && edir=$HOME/${edir#'~/'}
    if [[ $base == .* ]]; then
      list=( ${edir}${base}*(ND) )
    else
      list=( ${edir}${base}*(N) )
    fi
    list=( ${list[1,CAMEL_BAR_MAX]} )
    local f name
    for f in $list; do
      name=${f##*/}
      if [[ -d $f ]]; then
        _camel_bar_items+=( "$name/" )
        _camel_bar_repl+=( "$dir${(q)name}/" )
      else
        _camel_bar_items+=( "$name" )
        _camel_bar_repl+=( "$dir${(q)name} " )
      fi
    done
  fi
}

_camel_bar_setup() {
  emulate -L zsh
  (( CAMEL_BAR )) || return 0
  local out=
  (( _camel_bar_rows && LINES > _camel_bar_lines )) &&
    out+=$'\e7\e['"$(( _camel_bar_rows + 1 ))"$';1H\e[J\e8'
  out+=$'\e7\e[r\e8'
  if (( LINES < 8 )); then
    _camel_bar_rows=0
  else
    _camel_bar_rows=$(( LINES - 3 ))
    out+=$'\eD\eD\eD\e[3A\e7\e[1;'"$_camel_bar_rows"$'r\e8'
  fi
  _camel_bar_lines=$LINES _camel_bar_cols=$COLUMNS
  print -rn -- "$out" > $TTY
}

_camel_bar_draw() {
  emulate -L zsh
  setopt extendedglob
  (( LINES != _camel_bar_lines || COLUMNS != _camel_bar_cols )) && _camel_bar_setup
  (( _camel_bar_rows )) || return 0
  local -i n=$#_camel_bar_items maxw=$(( COLUMNS > 40 ? COLUMNS - 10 : COLUMNS - 1 )) w i last

  local -a disp widths
  local item
  for item in $_camel_bar_items; do
    if (( ${(m)#item} > maxw - 2 )); then
      while (( ${(m)#item} > maxw - 3 )); do item=${item[1,-2]}; done
      item+='…'
    fi
    disp+=( "$item" ) widths+=( ${(m)#item} )
  done

  (( _camel_bar_sel < _camel_bar_off )) && _camel_bar_off=_camel_bar_sel
  while (( n )); do
    w=1 last=_camel_bar_off
    for (( i = _camel_bar_off + 1; i <= n; i++ )); do
      (( w + widths[i] + 1 > maxw && i > _camel_bar_off + 1 )) && break
      (( w += widths[i] + 1 ))
      last=i
    done
    (( _camel_bar_sel + 1 <= last )) && break
    (( _camel_bar_off++ ))
  done

  local L="%F{$CAMEL_COLOR_LINE}" rule
  local top="$L┌" mid="$L│" bot="$L└"
  if (( n )); then
    for (( i = _camel_bar_off + 1; i <= last; i++ )); do
      rule=${(l:widths[i]::─:)}
      item=${disp[i]//\%/%%}
      (( i == _camel_bar_sel + 1 )) && item="%S$item%s"
      top+="$rule┬" mid+="%f$item$L│" bot+="$rule┴"
    done
    top="${top[1,-2]}┐%f" mid+="%f" bot="${bot[1,-2]}┘%f"
  else
    local -i inner=$(( COLUMNS - 2 ))
    rule=${(l:inner::─:)}
    top+="$rule┐%f" mid+="%f${(l:inner:: :)}$L│%f" bot+="$rule┘%f"
  fi

  top=${(%)top} mid=${(%)mid} bot=${(%)bot}
  local -i r=_camel_bar_rows
  print -rn -- $'\e7\e['"$(( r + 1 ))"$';1H\e[2K'"$top"$'\e['"$(( r + 2 ))"$';1H\e[2K'"$mid"$'\e['"$(( r + 3 ))"$';1H\e[2K'"$bot"$'\e8' > $TTY
  _camel_bar_drawn=( ${(m)#${(S)top//$'\e'\[[0-9;]#m}} ${(m)#${(S)mid//$'\e'\[[0-9;]#m}} ${(m)#${(S)bot//$'\e'\[[0-9;]#m}} )
}

_camel_bar_update() {
  if [[ $LBUFFER != $_camel_bar_key ]]; then
    _camel_bar_key=$LBUFFER
    _camel_bar_sel=0 _camel_bar_off=0
    _camel_bar_collect
  fi
}

typeset -gi _camel_bar_fd=-1 _camel_bar_pending=0
typeset -gF _camel_bar_winch=0

_camel_bar_open_pipe() {
  local fifo=${TMPDIR:-/tmp}/camel-zsh.$$.$RANDOM
  mkfifo -m 600 $fifo 2>/dev/null || return 1
  exec {_camel_bar_fd}<>$fifo
  rm -f $fifo
  zle -N _camel-bar-fd _camel_bar_on_fd
  zle -F -w $_camel_bar_fd _camel-bar-fd
}

_camel_bar_on_fd() {
  local x
  read -r -u $1 -k 1 x
  [[ -n $2 ]] && { zle -F $1; return }
  [[ $x == x ]] && _camel_bar_pending=0
  (( EPOCHREALTIME - _camel_bar_winch < 0.25 )) && return
  _camel_bar_draw
}

_camel_bar_resized() {
  _camel_bar_winch=$EPOCHREALTIME
  _camel_bar_drawn=()
  if (( _camel_bar_fd >= 0 )); then
    ( sleep 0.3; print -rn -- w >&$_camel_bar_fd ) &!
  else
    _camel_bar_draw
  fi
}

typeset -gA _camel_bar_fdh

_camel_bar_wrap_fds() {
  local line fd h kind
  local -a w
  for line in "${(@f)$(zle -F -L 2>/dev/null)}"; do
    w=( ${(z)line} )
    if [[ $w[3] == -w ]]; then
      kind=w fd=$w[4] h=$w[5]
    else
      kind=f fd=$w[3] h=$w[4]
    fi
    [[ $fd == <-> && -n $h ]] || continue
    [[ $h == (_camel-bar-fd|_camel_bar_fd_wrap|_camel-bar-fd-wrap) ]] && continue
    _camel_bar_fdh[$fd]="$kind $h"
    if [[ $kind == w ]]; then
      zle -F -w $fd _camel-bar-fd-wrap
    else
      zle -F $fd _camel_bar_fd_wrap
    fi
  done
}

_camel_bar_fd_wrap() {
  local h=${_camel_bar_fdh[$1]#f }
  [[ -n $h ]] && $h "$@"
  _camel_bar_schedule
}

_camel_bar_fd_wrap_widget() {
  local h=${_camel_bar_fdh[$1]#w }
  [[ -n $h ]] && zle $h "$@"
  _camel_bar_schedule
}

_camel_bar_schedule() {
  if (( _camel_bar_fd < 0 )); then
    _camel_bar_draw
  elif (( ! _camel_bar_pending )); then
    _camel_bar_pending=1
    print -rn -- x >&$_camel_bar_fd
  fi
}

_camel_bar_redraw() {
  emulate -L zsh
  (( CAMEL_BAR )) || return 0
  [[ $CONTEXT == start ]] || return 0
  [[ $LASTWIDGET == _camel-bar-fd ]] && return 0
  _camel_bar_update
  _camel_bar_schedule
}

_camel_bar_line_init() {
  (( CAMEL_BAR )) || return 0
  _camel_bar_wrap_fds
  _camel_bar_redraw
}

_camel_bar_wants_screen() {
  emulate -L zsh
  setopt extendedglob
  local -a words=( ${(z)1} ) seen
  local w
  local -i i=1 cmdpos=1
  while (( i <= $#words )); do
    w=${words[i]}
    if [[ $w == (\;|\||\|\||\&|\&\&|\|\&|\(|\{|\!) ]]; then
      cmdpos=1
    elif (( cmdpos )) &&
         [[ $w != [[:alpha:]_][[:alnum:]_]#=* &&
            $w != (sudo|doas|command|exec|nohup|env|time|noglob|builtin) &&
            $w != -* ]]; then
      if (( ${+aliases[$w]} && ! ${seen[(Ie)$w]} )); then
        seen+=( $w )
        words[i]=( ${(z)aliases[$w]} )
        continue
      fi
      (( ${CAMEL_BAR_RELEASE[(Ie)${w:t}]} )) && return 0
      cmdpos=0
    fi
    (( i++ ))
  done
  return 1
}

_camel_bar_release() {
  (( _camel_bar_rows )) || return 0
  print -rn -- $'\e7\e[r\e['"$(( _camel_bar_rows + 1 ))"$';1H\e[J\e8' > $TTY 2>/dev/null
  _camel_bar_rows=0 _camel_bar_lines=0 _camel_bar_drawn=()
}

_camel_bar_line_finish() {
  emulate -L zsh
  (( CAMEL_BAR )) || return 0
  if _camel_bar_wants_screen "$BUFFER"; then
    _camel_bar_release
    return 0
  fi
  _camel_bar_key=$'\0'
  _camel_bar_sel=0 _camel_bar_off=0
  _camel_bar_commands
  _camel_bar_items=( $_camel_bar_idle )
  _camel_bar_items=( ${_camel_bar_items[1,CAMEL_BAR_MAX]} )
  _camel_bar_draw
}

_camel_bar_precmd() {
  _camel_bar_setup
}

_camel_bar_exit() {
  _camel_bar_release
}

_camel-bar-next() {
  (( $#_camel_bar_items )) || return 1
  (( _camel_bar_sel = (_camel_bar_sel + 1) % $#_camel_bar_items ))
}

_camel-bar-prev() {
  (( $#_camel_bar_items )) || return 1
  (( _camel_bar_sel = (_camel_bar_sel - 1 + $#_camel_bar_items) % $#_camel_bar_items ))
}

_camel-bar-insert() {
  (( $#_camel_bar_items )) || return 1
  LBUFFER=${LBUFFER[1,$(( $#LBUFFER - _camel_bar_wlen ))]}${_camel_bar_repl[_camel_bar_sel + 1]}
}

if (( CAMEL_BAR )); then
  zle -N _camel-bar-next
  zle -N _camel-bar-prev
  zle -N _camel-bar-insert
  zle -N _camel-bar-fd-wrap _camel_bar_fd_wrap_widget
  _camel_bar_open_pipe
  add-zle-hook-widget line-init       _camel_bar_line_init
  add-zle-hook-widget line-pre-redraw _camel_bar_redraw
  add-zle-hook-widget line-finish     _camel_bar_line_finish
  add-zsh-hook precmd  _camel_bar_precmd
  add-zsh-hook zshexit _camel_bar_exit

  () {
    local km
    for km in emacs viins; do
      bindkey -M $km '^[[1;3C' _camel-bar-next
      bindkey -M $km '^[[1;3D' _camel-bar-prev
      bindkey -M $km '^[[1;3B' _camel-bar-insert
      bindkey -M $km '^[^I'    _camel-bar-insert
    done
  }
fi

(( CAMEL_WELCOME )) && _camel_welcome
