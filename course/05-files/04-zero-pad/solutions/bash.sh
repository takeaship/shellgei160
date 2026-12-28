for d in */; do d=${d%/}; [[ $d =~ ^[0-9]+$ ]] && mv -- "$d" "$(printf %04d "$d")"; done
