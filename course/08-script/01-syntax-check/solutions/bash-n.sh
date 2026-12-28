bash -n fb.bash 2>&1 | sed -n 's/^\(fb\.bash\): line \([0-9]*\):.*/\1:\2/p' | sort -u
