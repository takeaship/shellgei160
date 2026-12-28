sed -i -e 's/mkdir -p \$dest/mkdir -p "$dest"/' -e 's/in \$@/in "$@"/' -e 's|cp \$f \$dest/|cp -- "$f" "$dest/"|' -e 's/< \$f)/< "$f")/' backup.sh
