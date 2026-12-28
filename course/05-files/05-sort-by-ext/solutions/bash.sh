for f in *.*; do [[ -f $f ]] || continue; mkdir -p -- "${f##*.}" && mv -- "$f" "${f##*.}/"; done
