git clone -q repo.bundle repo && cd repo && git shortlog -sn HEAD | sed 's/^ *//; s/\t/ /'
