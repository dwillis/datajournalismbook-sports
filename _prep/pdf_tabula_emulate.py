"""Rebuild the CSVs a student would export from Tabula (stream mode) for the
MPSSAA record-book PDFs used in Unit 5. Each word is assigned to a column by
its left x position, the way Tabula's stream extraction does, using
`pdftotext -bbox`. Usage: python3 _prep/pdf_tabula_emulate.py (from book root)
"""
import csv, re, subprocess, html

def words(pdf):
    out = subprocess.run(["pdftotext", "-bbox", pdf, "-"], capture_output=True, text=True).stdout
    pages = out.split("<page ")[1:]
    rx = re.compile(r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)</word>')
    return [[(float(a), float(b), html.unescape(t)) for a, b, c, d, t in rx.findall(p)] for p in pages]

def lines(ws, ymin=0, ymax=10_000, tol=3.0):
    """Group words whose tops are within `tol` points into one line."""
    groups = []  # [y_anchor, [(x, t), ...]]
    for x, y, t in sorted((w for w in ws if ymin < w[1] < ymax), key=lambda w: w[1]):
        if groups and y - groups[-1][0] <= tol:
            groups[-1][1].append((x, t))
        else:
            groups.append([y, [(x, t)]])
    return [sorted(v) for _, v in groups]

def split(line, starts):
    cells = [[] for _ in starts]
    for x, t in line:
        i = max(j for j, s in enumerate(starts) if x >= s - 2) if x >= starts[0] - 2 else 0
        cells[i].append(t)
    return [" ".join(c) for c in cells]

def write(path, rows, lineterminator="\r\n"):
    with open(path, "w", newline="") as f:
        csv.writer(f, lineterminator=lineterminator).writerows(rows)
    print(path, len(rows), "rows")

# 1. Indoor track honor roll: autodetected tables, one per page, header row on each page
rows = []
for page in words("pdfs/mpssaa_girls_indoor_track_honor_roll.pdf"):
    ls = lines(page)
    hdr = next(l for l in ls if l[0][1] == "Year")
    xs = [x for x, t in hdr]
    labels = [t for x, t in hdr]
    # header words: Year Class Team Champion Coach 2nd Place Coach Site
    starts = [xs[0], xs[1], xs[2], xs[4], xs[5], xs[7], xs[8]]
    hy = None
    for l in ls:
        cells = split(l, starts)
        if l is hdr:
            rows.append(["Year", "Class", "Team Champion", "Coach", "2nd Place", "Coach", "Site"])
            hy = True
        elif hy and re.fullmatch(r"\d{4}", cells[0]) or (hy and cells[0] == "" and any(cells)):
            if not re.fullmatch(r"\d+", " ".join(t for _, t in l)):  # page numbers
                rows.append(cells)
write("data/tabula-mpssaa_girls_indoor_track_honor_roll.csv", rows)

# 2/3. Four-class champions pages: box drawn around the data only (no headers)
def champions(pdf, out):
    page = words(pdf)[0]
    ls = lines(page)
    cls = [x for x, y, t in page if t == "CLASS"]
    yr = min(x for x, y, t in page if re.fullmatch(r"\d{4}", t))
    top = max(y for x, y, t in page if t == "CLASS") + 5
    starts = [yr] + sorted(cls)
    rows = []
    for l in lines(page, ymin=top):
        text = " ".join(t for _, t in l)
        if re.fullmatch(r"\d+", text):
            continue  # page number
        rows.append(split(l, starts))
    write(out, rows)

champions("pdfs/mpssaa_girls_basketball_champions_1996_2025.pdf",
          "data/tabula-mpssaa_girls_basketball_champions_1996_2025.csv")
champions("pdfs/mpssaa_softball_champions_2007_2025.pdf",
          "_prep/answer_keys/tabula-mpssaa_softball_champions_2007_2025.csv")

# 4. Softball 1976-2006 (lab_05 Q4): two tables on one page, AA/A/B/C (1978-88)
#    and 4A/3A/2A/1A (1989-2006). Two boxes around the data rows only, exported
#    together; the 1976-77 rows and the CLASS header lines are left out.
page = words("pdfs/mpssaa_softball_champions_1976_2006.pdf")[0]
cls = sorted(set(round(x) for x, y, t in page if t == "CLASS"))
yr = min(x for x, y, t in page if t == "1978")
top = min(y for x, y, t in page if t == "1978") - 2
rows = []
for l in lines(page, ymin=top):
    text = " ".join(t for _, t in l)
    if re.fullmatch(r"\d+", text) or text.startswith("CLASS"):
        continue
    rows.append(split(l, [yr] + cls[:4]))
write("_prep/answer_keys/tabula-mpssaa_softball_champions_1976_2006.csv", rows)

# Students extract the newer page themselves. Supply the older games in the
# same long format, preserving the class names in effect for each season.
history = []
for year, *cells in rows:
    if not year.isdigit():
        continue
    classes = ("AA", "A", "B", "C") if int(year) <= 1988 else ("4A", "3A", "2A", "1A")
    for division, cell in zip(classes, cells):
        game = re.fullmatch(r"(.+) ((\d+)-(\d+))(?: (\(.*\)))?", cell)
        if not game:
            raise ValueError(f"Check the {year} {division} game: {cell}")
        school, score, winner, loser, note = game.groups()
        history.append([year, division, school, score, note, winner, loser])
if len(history) != 116 or {int(row[0]) for row in history} != set(range(1978, 2007)):
    raise ValueError("Expected four softball champions per year from 1978 through 2006")
write("labs/lab_05/data/softball_champions_1978_2006.csv",
      [["year", "class", "school", "score", "note", "winner_runs", "loser_runs"]] + history,
      lineterminator="\n")
