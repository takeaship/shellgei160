fd -t d -d 1 '^[0-9]+$' . -x bash -c 'mv -- "$1" "$(printf %04d "$1")"' _ {/}
