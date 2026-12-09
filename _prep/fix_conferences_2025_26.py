"""Apply _prep/conference_fixes_2025_26.csv to the 2025-26 roster CSVs, changing only
the conference field on each line so the files' quoting and formatting stay the same."""
import csv, sys
fixes = {r["team"]: (r["old"], r["new"]) for r in csv.DictReader(open("_prep/conference_fixes_2025_26.csv"))}
for path, team_col, conf_col in [("data/wbb_rosters_2025_26.csv", "team", "conference"),
                                 ("data/wbb_rosters_2025_26_raw.csv", "Team", "Conference")]:
    lines = open(path, newline="").read().split("\n")
    header = next(csv.reader([lines[0]]))
    ti, ci = header.index(team_col), header.index(conf_col)
    out, changed = [lines[0]], 0
    for line in lines[1:]:
        if line.strip():
            rec = next(csv.reader([line]))
            assert len(rec) == len(header), (path, line)
            if rec[ti] in fixes and rec[ci] == fixes[rec[ti]][0]:
                old, new = fixes[rec[ti]]
                # rebuild the line by locating the conference field between its neighbors
                parts = list(csv.reader([line]))[0]
                for q in ('"%s"' % old, old):
                    left = line.rsplit("," + q + ",", 1) if ci < len(header) - 1 else None
                    if left and len(left) == 2 and next(csv.reader([left[0]])).__len__() == ci:
                        line = left[0] + "," + q.replace(old, new) + "," + left[1]
                        changed += 1
                        break
                else:
                    sys.exit("could not fix: " + line)
        out.append(line)
    open(path, "w", newline="").write("\n".join(out))
    print(path, changed, "rows changed")
