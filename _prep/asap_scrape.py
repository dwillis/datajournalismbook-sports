"""Scrape ASAP Sports press conference transcripts for women's basketball:
the NCAA women's tournament and the Big Ten women's tournament, 2018-2026.

Pages are cached in _prep/raw/asap/pages/ so the script can be rerun without
hitting the site again. Writes _prep/raw/asap/pressers_turns.csv: one row per
answer (a speaker's turn), with questions and the moderator dropped.

Transcripts are (c) ASAP Sports; credit them wherever the data is used.
Usage (from the book root): python3 -I _prep/asap_scrape.py
"""
import csv, hashlib, html, os, re, sys, time, urllib.parse, urllib.request

BASE = "https://www.asapsports.com/"
CACHE = "_prep/raw/asap/pages"
OUT = "_prep/raw/asap/pressers_turns.csv"
YEARS = range(2018, 2027)
os.makedirs(CACHE, exist_ok=True)


def fetch(url):
    path = os.path.join(CACHE, hashlib.md5(url.encode()).hexdigest() + ".html")
    if os.path.exists(path):
        return open(path, encoding="latin-1").read()
    for attempt in range(3):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (course data prep)"})
            body = urllib.request.urlopen(req, timeout=60).read().decode("latin-1")
            break
        except Exception as e:  # retry slowly on network errors
            print("retry", url, e, file=sys.stderr)
            time.sleep(10)
    else:
        return ""
    open(path, "w", encoding="latin-1").write(body)
    time.sleep(1.5)
    return body


def absolute(href):
    return urllib.parse.urljoin(BASE, html.unescape(href))


def wanted(title):
    t = title.upper().replace("’", "'")
    return "WOMEN" in t and ("NCAA" in t or "BIG TEN" in t) and "MEN'S BASKETBALL TOURNAMENT" not in t.replace("WOMEN'S", "")


def text_of(fragment):
    t = re.sub(r"<[^>]+>", " ", fragment)
    t = html.unescape(t).replace("\xa0", " ")
    return re.sub(r"\s+", " ", t).strip()


def parse_interview(page, interview_id, event_title):
    title = re.search(r"<title>(.*?)</title>", page, re.S)
    date = re.search(r"<h2>(.*?)</h2>", page)
    loc = re.search(r"<i>(.*?)</i>", page)
    # The transcript starts after the header block (speakers, location, venue, team).
    # Newer pages wrap each turn in <p>; pages from 2018-2020 separate turns with <br/>.
    loc_end = page.find("</i>", page.find("show_player.php?id="))
    after_h3 = [m.end() for m in re.finditer(r"</h3>", page[loc_end:loc_end + 3000])] if loc_end > 0 else []
    head_end = loc_end + (after_h3[-1] if after_h3 else 4) if loc_end > 0 else page.find("<p>")
    h3s = [text_of(h) for h in re.findall(r"<h3>(.*?)</h3>", page[:head_end] if head_end > 0 else page, re.S)]
    speakers_linked = [text_of(h) for h in re.findall(r'<h3><a href="[^"]*show_player[^"]*">(.*?)</a></h3>', page)]
    others = [h for h in h3s if h not in speakers_linked]
    # after the speakers come the venue, sometimes a team, then "Media Conference" or similar
    team, session = "", ""
    for h in others[1:]:
        if re.search(r"conference|press|media|postgame|pregame|availability|interview", h, re.I):
            session = session or h
        elif not team:
            team = h
    body = page[head_end:page.find("</td>", head_end)] if head_end > 0 else ""
    paras = [text_of(p) for p in re.split(r"</?p>|<br\s*/?>", body)]
    paras = [p for p in paras if p and not p.startswith("FastScripts Transcript")]
    score = ""
    if paras and re.match(r"^[^:]{2,60} - \d+, [^:]{2,60} - \d+$", paras[0]):
        score = paras.pop(0)
    turns, current = [], None
    for p in paras:
        if p.startswith("Q.") or p.startswith("Q "):
            current = None
            continue
        m = re.match(r"^([A-Z][A-Z .'\-]+?(?: [A-Z][A-Z.'\-]+)*):\s+(.*)$", p)
        if m and m.group(1) == m.group(1).upper():
            name = m.group(1).strip()
            if name in ("THE MODERATOR", "MODERATOR"):
                current = None
                continue
            current = {"speaker": name, "text": m.group(2)}
            turns.append(current)
        elif current is not None:
            current["text"] += "\n" + p
    rows = []
    for i, t in enumerate(turns, 1):
        rows.append({
            "interview_id": interview_id,
            "date": date.group(1).strip() if date else "",
            "event": event_title,
            "page_title": text_of(title.group(1)) if title else "",
            "location": text_of(loc.group(1)) if loc else "",
            "team_header": team,
            "session": session,
            "score_line": score,
            "speakers_listed": "; ".join(speakers_linked),
            "turn": i,
            "speaker": t["speaker"],
            "text": t["text"],
        })
    return rows


def main():
    rows, seen = [], set()
    for year in YEARS:
        ypage = fetch(f"{BASE}show_year.php?category=11&year={year}")
        events = re.findall(r'href="((?:http://www\.asapsports\.com/)?show_events\.php\?event_id=\d+[^"]*)"', ypage)
        events = [e for e in dict.fromkeys(events)
                  if wanted(urllib.parse.unquote_plus(html.unescape(e).split("title=")[-1]))]
        print(year, len(events), "events", file=sys.stderr)
        for e in events:
            event_title = urllib.parse.unquote_plus(html.unescape(e).split("title=")[-1])
            epage = fetch(absolute(e))
            days = dict.fromkeys(re.findall(r'href="(http://www\.asapsports\.com/show_event\.php\?event_id=[^"]*)"', epage))
            for d in days:
                dpage = fetch(absolute(d))
                for iid in dict.fromkeys(re.findall(r'show_interview\.php\?id=(\d+)', dpage)):
                    if iid in seen:
                        continue
                    seen.add(iid)
                    ipage = fetch(f"{BASE}show_interview.php?id={iid}")
                    rows.extend(parse_interview(ipage, iid, event_title))
        print(year, "interviews so far:", len(seen), "turns:", len(rows), file=sys.stderr)
    with open(OUT, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader()
        w.writerows(rows)
    print("wrote", len(rows), "turns from", len(seen), "interviews", file=sys.stderr)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "test":
        page = open("_prep/raw/asap/int_test.html", encoding="latin-1").read()
        for r in parse_interview(page, "206119", "test")[:6]:
            print({k: (v[:80] if isinstance(v, str) else v) for k, v in r.items()})
    else:
        main()
