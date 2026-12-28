awk '{printf "%03d %s\n", $1, $2}' scores.txt | sort | join -a 1 -e 0 -o 0,1.2,2.2 students.txt -
