grep -rcwE --include='*.py' --exclude-dir=migrations --exclude-dir='.*' 'TODO|FIXME' | grep -v ':0$' | sort
