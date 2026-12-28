for e in utf-8 euc-jp shift_jis; do rg -H -E "$e" 田代 meme_*; done | tr -d '\r' | sort
