bash setup.sh && cd repo && git ls-files -m -z | grep -z '\.py$' | xargs -0 git add
