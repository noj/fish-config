# Create an endra worktree, open Claude beside this pane and build what a fresh
# checkout needs.
function wtn --description "Create an endra worktree with Claude beside it"
  set -l dir ~/work/wt/endra/$argv[1]
  endra-worktree $argv; and cd $dir; or return
  if set -q REX_BLOCK
    set -l block (rex split -b $REX_BLOCK --split=left --ratio 60 -c $dir --json \
      | jq -r --arg self $REX_BLOCK '.block_ids[] | select(. != $self)')
    rex send -b $block claude; and rex send-key -b $block enter
  end
  pnpm install --frozen-lockfile; and pnpm build:model
end
