# Open a PR review from inside its worktree. "review open" can take minutes, so
# create the worktree first.
function rvw --description "Review a PR in its worktree"
  set -l dir ~/work/wt/endra/pr/$argv[1]
  test -d $dir; or endra-worktree pr $argv[1]; or return
  cd $dir; and review open $argv[1]
end
