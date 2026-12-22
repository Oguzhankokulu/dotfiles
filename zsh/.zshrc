HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000

setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE

# Created by newuser for 5.9

# Enable completion
autoload -Uz compinit
compinit

zstyle ':completion:*' menu select

# Enable autosuggestions (gray text)
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh


# Enable Starship
eval "$(starship init zsh)"


source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# --- Custom Fastfetch Function ---
fastfetch() {
    # 1. If you type extra flags (like fastfetch --help), run standard fastfetch
    if [ $# -gt 0 ]; then
        command fastfetch "$@"
        return
    fi

    # 2. Random Logo Logic
    LOGO_DIR="$HOME/.config/fastfetch/logos"

    # Find a random file (if directory exists)
    if [ -d "$LOGO_DIR" ]; then
        RANDOM_LOGO=$(find "$LOGO_DIR" -type f | shuf -n 1)
    fi

    # 3. Run Fastfetch with the logo AND the custom layout
    if [ -n "$RANDOM_LOGO" ] && [ -f "$RANDOM_LOGO" ]; then
        # Added --config to point to your layout file
        command fastfetch --config "$HOME/.config/fastfetch/layout.jsonc" --logo "$RANDOM_LOGO" --logo-type file --logo-color-1 red --logo-color-2 white
    else
        # Fallback if no logo found
        command fastfetch --config "$HOME/.config/fastfetch/layout.jsonc"
    fi
}

# Run this function once on terminal startup
fastfetch

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('/home/oguzhan/miniconda3/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "/home/oguzhan/miniconda3/etc/profile.d/conda.sh" ]; then
        . "/home/oguzhan/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="/home/oguzhan/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

export PATH="$HOME/.local/bin:$PATH"

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

export PATH="$HOME/.pyenv/bin:$PATH"
eval "$(pyenv init -)"
eval "$(pyenv virtualenv-init -)"

# --- VS Code tunnel ---
alias tunnel-on='systemctl --user start code-tunnel && echo "https://vscode.dev/tunnel/$CODE_TUNNEL_NAME"'
alias tunnel-off='systemctl --user stop code-tunnel'
alias tunnel-auto-on='systemctl --user enable code-tunnel'
alias tunnel-auto-off='systemctl --user disable code-tunnel'
alias tunnel-status='systemctl --user status code-tunnel --no-pager'

# --- tmux ---
alias tm='tmux new -A -s'      # tm crossbar  → create or attach
alias tl='tmux ls'
alias tk='tmux kill-session -t'


# --- secrets (kept outside the repo, chmod 600) ---
[ -f ~/.secrets.zsh ] && source ~/.secrets.zsh
