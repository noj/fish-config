# Remove clean worktrees (and their branches) whose changes have landed on
# origin/main. Squash-aware: compares the branch's net diff against main's patch-ids.
function wtgc --description "Remove worktrees whose changes landed on origin/main"
  set -l main (git worktree list --porcelain | string replace -rf '^worktree ' '')[1]
  test -n "$main"; or return 1
  git -C $main fetch -q origin main; or echo "wtgc: fetch failed, using stale origin/main"

  set -l dirs
  set -l branches
  set -l dir
  for line in (git -C $main worktree list --porcelain)
    switch $line
      case 'worktree *'
        set dir (string replace 'worktree ' '' -- $line)
      case 'branch *'
        set -l branch (string replace 'branch refs/heads/' '' -- $line)
        if test "$dir" = "$main"; or test -n "$(git -C $dir status --porcelain)"
          continue
        end
        set -l base (git -C $main merge-base origin/main $branch); or continue
        set -l squashed (git -C $main commit-tree "$branch^{tree}" -p "$base" -m _); or continue
        if string match -q -- '-*' (git -C $main cherry origin/main "$squashed")
          set -a dirs $dir
          set -a branches $branch
        end
    end
  end
  git -C $main worktree prune

  if not set -q dirs[1]
    echo "wtgc: nothing to remove"
    return
  end
  printf '  %s\n' $dirs
  read -l -n 1 -P "Remove "(count $dirs)" worktrees and branches? [y/N] " reply; or return
  string match -qi y -- "$reply"; or return

  for d in $dirs
    string match -q -- "$d/*" "$PWD/"; and cd $main
  end
  for i in (seq (count $dirs))
    git -C $main worktree remove $dirs[$i]; and git -C $main branch -D $branches[$i]
  end
end
