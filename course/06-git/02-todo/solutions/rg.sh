git clone -q repo.bundle repo && cd repo && git ls-files -z | xargs -0 rg -n -H --sort path 'TODO|FIXME'
