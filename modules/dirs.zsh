# Directory navigation without `cd`: a directory name alone (`..`, `~`, `src`)
# changes into it; `-` goes back; `...`/`....` go up two or three levels.
# `cd` pushes onto the directory stack, so `cd -2` / `dirs -v` reach further back.
setopt autocd autopushd pushdignoredups pushdminus
alias -- -='cd -'
alias ...='cd ../..' ....='cd ../../..'

return 0
