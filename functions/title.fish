function title --description "Set the terminal window or tab title"
  printf '\e]0;%s\a' "$argv"
end
