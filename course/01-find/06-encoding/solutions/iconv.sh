for f in meme_*; do for e in UTF-8 EUC-JP SHIFT_JIS; do iconv -f "$e" -t UTF-8 "$f" 2>/dev/null | grep 田代 | sed "s/^/$f:/"; done; done | tr -d '\r' | sort
