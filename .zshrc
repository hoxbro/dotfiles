# General settings
export EDITOR='nvim'
export TERM='xterm-256color'
export GPG_TTY=$TTY

# Speed up zsh startup
if [[ -z "$ZSH_EXECUTION_STRING" ]]; then
    source ~/.config/zsh/zsh-defer/zsh-defer.plugin.zsh
else
    function zsh-defer() { eval "$@" &>/dev/null }
fi

# oh-my-zsh features
source ~/.config/zsh/omz.zsh
zsh-defer source ~/.config/zsh/omz-sudo.zsh

# Fish-like features
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
zsh-defer source ~/.config/zsh/zsh-autosuggestions/zsh-autosuggestions.zsh
zsh-defer source ~/.config/zsh/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# My settings
fpath+=(~/bin ~/.local/bin)
export PATH=~/bin:~/.local/bin:~/.cargo/bin:$PATH

alias vim='nvim'
alias ls='eza'
alias ll='eza -l --octal-permissions'
alias la='eza -la --octal-permissions'
alias tree='eza --tree --git-ignore'
mkcdir() { mkdir -p -- "$1" && cd -- "$1" }

export COLOR_LIGHT='#90a0bf'
export COLOR_DARK='#21283b'

alias wol='curl -X POST http://10.0.1.2:8000/wol && ping 10.0.1.11'
alias t='tmux-sessionizer'
alias sync-dotfiles='stow -d ~/dotfiles -R . --no-folding'
alias zsh-reload="exec zsh"
alias ansi-remove='sed "s/\x1B\[[0-9;]*[a-zA-Z]//g"'
# alias mergetool='nvim -c DiffviewOpen'
alias prek-update="prek autoupdate --freeze \
    --include-tag='v*' --include-tag='[0-9]*' \
    --exclude-tag='*a*' --exclude-tag='*b*' --exclude-tag='*rc*' && \
    prek run --all-files"

bootwindows() {
    sudo efibootmgr -n $(efibootmgr | grep "Windows" | grep -oE '[0-9]+') >/dev/null
    echo "Booting up from Windows on next boot"
}

__env_vars() {
    export SUDO_EDITOR=$(command -v nvim)
    source ~/.env || true

    if [[ -n "$WSL_DISTRO_NAME" ]]; then
        alias open='explorer.exe'
    elif [[ "$OSTYPE" == linux* ]]; then
        open() { xdg-open "$@" &>/dev/null &! }
    elif [[ "$OSTYPE" == (msys|cygwin)* ]]; then
        alias open='start'
    fi

    unset -f __env_vars
}
zsh-defer __env_vars

# Python
export MKL_DEBUG_CPU_TYPE=5
export PYDEVD_DISABLE_FILE_VALIDATION=1
export JUPYTER_PLATFORM_DIRS=1
alias pipe='python -m pip install --no-deps --disable-pip-version-check -ve .'
alias ppt='pytest -n logical --dist loadgroup -qq'
alias pptx='pytest -n logical --dist loadscope --nbval-lax -qq -p no:randomly'
zsh-defer source ~/.config/zsh/python.zsh

# Holoviz
export HOLOVIZ_REP=~/projects/holoviz/repos/
export HOLOVIZ_DEV=~/projects/holoviz/
alias panel-kill='kill $(lsof -i :5006 -sTCP:LISTEN -t)'
zsh-defer source $HOLOVIZ_REP/holoviz-tools/holoviz.zsh

# Apps
export DISABLE_TELEMETRY=1
export DO_NOT_TRACK=1
__zoxide() { eval "$(zoxide init zsh)" && unset -f __zoxide }; zsh-defer __zoxide
__fzf() { eval "$(fzf --zsh)" && unset -f __fzf }; zsh-defer __fzf
__wt() { eval "$(wt config shell init zsh)" && unset -f __wt }; zsh-defer __wt
export FZF_DEFAULT_COMMAND="fd --type=f --hidden --follow --strip-cwd-prefix"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --follow --strip-cwd-prefix"
export FZF_DEFAULT_OPTS="\
--bind=shift-tab:down,tab:up,ctrl-b:preview-page-up,ctrl-f:preview-page-down \
--color=fg:$COLOR_LIGHT,fg+:$COLOR_DARK,bg+:$COLOR_LIGHT,prompt:1,pointer:$COLOR_LIGHT,hl:1,hl+:1 \
--gutter=' '"
export FZF_CTRL_T_OPTS="--preview 'bat --color=always -n --line-range :500 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --icons=always --tree --color=always {} | head -200'"
eval "$(starship init zsh)"

# Autocompletion
autoload -Uz compinit
zsh-defer compinit
