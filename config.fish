# My fish shell config, VI keybindings is the deal

if type -q eza
  alias ls 'eza --group-directories-first'
  alias tree 'eza --tree -h'
end

alias gs "git branch | fzf --preview 'git log -p main..{-1} --color=always {-1}' | cut -c 3- | xargs git switch"
alias gbd "git branch | fzf --preview 'git log -p main..{-1} --color=always {-1}' | cut -c 3- | xargs git branch -d"

abbr ll ls -l
abbr la ls -a

abbr vim nvim
abbr uvn uv run nvim

set -x EDITOR nvim
set -x VISUAL nvim

if set -q SSH_AUTH_SOCK_LOCAL
  set -gx SSH_AUTH_SOCK $SSH_AUTH_SOCK_LOCAL
end

# Linux-only settings
if test (uname) = Linux
  fish_add_path -g /usr/local/zig-linux-x86_64-0.13.0
  fish_add_path -g /usr/lib/emscripten

  set -g CC clang-19
  set -g CXX /usr/lib/llvm19/bin/clang++
  set -g CCACHE_DIR ~/.cache/ccache
  set -g EMROOT /usr/lib/emscripten/

  # Use the GNOME keyring agent unless something already set a socket
  set -q SSH_AUTH_SOCK; or set -gx SSH_AUTH_SOCK /run/user/(id -u)/gcr/ssh
end

if test (uname) = Darwin
  # fish_add_path prepends, so the last call here ends up first in PATH
  fish_add_path -g /Library/Frameworks/Python.framework/Versions/3.13/bin
  fish_add_path -g --move /opt/homebrew/bin
  set -gx PNPM_HOME ~/Library/pnpm
  fish_add_path -g $PNPM_HOME/bin
  fish_add_path -g /opt/homebrew/opt/rustup/bin
  fish_add_path --path --append ~/.docker/bin

  set -gx EM_LLVM_ROOT /opt/homebrew/opt/emscripten/libexec/llvm/bin
  set -gx EM_BINARYEN_ROOT /opt/homebrew/opt/emscripten/libexec/binaryen
  set -gx ENDRA_PCH 0
  set -gx BAT_THEME ansi
end

# User paths go ahead of the OS-specific ones above
fish_add_path -g ~/bin
fish_add_path -g ~/.local/bin
fish_add_path -g ~/go/bin
fish_add_path -g /usr/local/go/bin
fish_add_path -g ~/src/github.com/junegunn/fzf/bin
fish_add_path -g ~/.cargo/bin

if type -q kubecolor
  abbr k kubecolor
else if type -q kubectl
  abbr k kubectl
end

if type -q bat
  abbr cat bat -p
  set -q BAT_THEME; or set -gx BAT_THEME gruvbox-dark
end

if type -q zoxide
  zoxide init fish | source
end

# FZF setup
if type -q fzf
  fzf --fish | source

  # vesper
  set -gx FZF_DEFAULT_OPTS "\
  --color=fg:#fefefe,bg:#101010,hl:#ffc799
  --color=fg+:#d0d0d0,bg+:#232323,hl+:#99ffe4
  --color=info:#afaf87,prompt:#ff8080,pointer:#99ffe4
  --color=marker:#87ff00,spinner:#ffcfa8,header:#65737e"

  # Open git grep result in nvim
  function ggv
    set -l query $argv[1]
    set -l selection (git grep -n $query | fzf --reverse)

    if test -n "$selection"
      set -l file (echo $selection | cut -d: -f1)
      set -l line (echo $selection | cut -d: -f2)
      nvim +$line $file
    end
  end
end

# VI Key bindings
set -g fish_key_bindings fish_vi_key_bindings

bind --user -M insert \ck kill-line
bind --user -M normal \ck kill-line

bind --user -M insert \ca beginning-of-line
bind --user -M normal \ca beginning-of-line

bind --user -M insert \ce end-of-line
bind --user -M normal \ce end-of-line

bind --user -M insert \cp up-or-search
bind --user -M normal \cp up-or-search

bind --user -M insert \cn down-or-search
bind --user -M normal \cn down-or-search

bind --user -M insert \cr history-pager
bind --user -M normal \cr history-pager

bind --user -M insert \cf forward-word
bind --user -M normal \cf forward-word

bind --user -M insert \cb backward-word
bind --user -M normal \cb backward-word

# Drop stale direnv state inherited from a parent shell
set -e DIRENV_DIFF DIRENV_DIR DIRENV_FILE DIRENV_WATCHES

if type -q direnv
  direnv hook fish | source
end

function __update_environment_from_tmux --on-event fish_prompt
  set -q TMUX; or return
  for line in (tmux show-environment 2>/dev/null)
    if string match -q -- '-*' $line
      set -e (string sub -s 2 -- $line)
    else
      set -l kv (string split -m 1 = -- $line)
      set -gx $kv[1] $kv[2]
    end
  end
end

# This prompt will look something like this:
#
# [I] owl:~/s/g/n/monkey.odin (main)
# >
function fish_prompt -d "Write out the prompt"
  printf '%s%s%s:%s%s%s%s%s%s\n> ' \
        (set_color bryellow) \
        (prompt_hostname) \
        (set_color normal) \
        (set_color $fish_color_cwd) \
        (prompt_pwd) \
        (set_color normal) \
        (set_color brmagenta) \
        (fish_git_prompt) \
        (set_color normal)
end

## SSH agent bullshit
function __ssh_agent_is_started -d "check if ssh agent is already started"
  if begin; test -f $SSH_ENV; and test -z "$SSH_AGENT_PID"; end
    source $SSH_ENV > /dev/null
  end

  if test -z "$SSH_AGENT_PID"
    return 1
  end

  ps -ef | grep $SSH_AGENT_PID | grep -v grep | grep -q ssh-agent
  #pgrep ssh-agent
  return $status
end

function __ssh_agent_start -d "start a new ssh agent"
  ssh-agent -c | sed 's/^echo/#echo/' > $SSH_ENV
  chmod 600 $SSH_ENV
  source $SSH_ENV > /dev/null
  true  # suppress errors from setenv, i.e. set -gx
end


function fish_ssh_agent --description "Start ssh-agent if not started yet, or uses already started ssh-agent."
  if test -z "$SSH_ENV"
    set -xg SSH_ENV $HOME/.ssh/environment
  end

  if not __ssh_agent_is_started
    __ssh_agent_start
  end
end


# BEGIN opam configuration
test -r "$HOME/.opam/opam-init/init.fish" && source "$HOME/.opam/opam-init/init.fish" > /dev/null 2> /dev/null; or true
# END opam configuration
# set --global --export HOMEBREW_PREFIX "/home/linuxbrew/.linuxbrew";
# set --global --export HOMEBREW_CELLAR "/home/linuxbrew/.linuxbrew/Cellar";
# set --global --export HOMEBREW_REPOSITORY "/home/linuxbrew/.linuxbrew/Homebrew";
# fish_add_path --global --move --path "/home/linuxbrew/.linuxbrew/bin" "/home/linuxbrew/.linuxbrew/sbin";
# if test -n "$MANPATH[1]"; set --global --export MANPATH '' $MANPATH; end;
# if not contains "/home/linuxbrew/.linuxbrew/share/info" $INFOPATH; set --global --export INFOPATH "/home/linuxbrew/.linuxbrew/share/info" $INFOPATH; end;
