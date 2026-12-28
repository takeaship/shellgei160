find . -mindepth 1 -maxdepth 1 -type d -name '[0-9]*' | sed 's|^\./||' | awk '{printf "%s %04d\n", $1, $1}' | xargs -n 2 mv --
