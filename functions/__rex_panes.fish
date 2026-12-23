function __rex_panes --description "List the other Rex panes: cwd, session, block, program"
  for session in (rex --autostart=false ls --json 2>/dev/null | jq -r '.sessions[].session_id')
    for block in (rex block ls -s $session --json | jq -r '.blocks[].block_id')
      test "$block" = "$REX_BLOCK"; and continue
      rex block call -s $session -b $block process 2>/dev/null \
        | jq -r --arg s $session --arg b $block '.foreground | select(.cwd)
          | [.cwd, $s, $b, (.argv0 // .name | split("/") | last)] | @tsv'
    end
  end
end
