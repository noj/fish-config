function wt --description "cd to a git worktree of the current repo via fzf"
  set -l dir (git worktree list | fzf --height 40% --reverse --query "$argv" --select-1 | awk '{print $1}')
  and test -n "$dir"
  and cd $dir
end
