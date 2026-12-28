shellcheck -f gcc fb.bash | cut -d: -f1,2 | sort -u
