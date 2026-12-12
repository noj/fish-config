# Delete local branches whose changes have landed on origin/main. Same squash-aware
# check as wtgc; branches checked out in a worktree are left to wtgc.
function brgc --description "Delete local branches whose changes landed on origin/main"
  git fetch -q origin main; or echo "brgc: fetch failed, using stale origin/main"

  set -l branches
  for branch in (git for-each-ref refs/heads \
      --format='%(if)%(worktreepath)%(then)%(else)%(refname:short)%(end)')
    test -z "$branch"; or test "$branch" = main; and continue
    if git merge-base --is-ancestor $branch origin/main
      set -a branches $branch
      continue
    end
    set -l base (git merge-base origin/main $branch); or continue
    set -l squashed (git commit-tree "$branch^{tree}" -p "$base" -m _); or continue
    if string match -q -- '-*' (git cherry origin/main "$squashed")
      set -a branches $branch
    end
  end

  if not set -q branches[1]
    echo "brgc: nothing to remove"
    return
  end
  printf '  %s\n' $branches
  read -l -n 1 -P "Delete "(count $branches)" branches? [y/N] " reply; or return
  string match -qi y -- "$reply"; or return
  git branch -D $branches
end
