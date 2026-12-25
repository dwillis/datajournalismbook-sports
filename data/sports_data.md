# Sports edition data files

Assembled 2026-11-05 for the sports edition of the book; conversion finished 2026-12-08. Religion-edition data, images and student files have been removed (see "Retired" below).

## Rosters (people and places)
Source: [Sports-Roster-Data/womens-college-basketball](https://github.com/Sports-Roster-Data/womens-college-basketball). Credit: Sports Roster Data project, University of Maryland.

| File | Rows | Notes | Planned chapters |
|---|---|---|---|
| `wbb_rosters_2020_21.csv` … `wbb_rosters_2026_27.csv` | 14–16k each | Cleaned rosters for all NCAA divisions. Original scraped columns (`position`, `year`, `hometown`, `homestate`, `high_school`) sit beside cleaned ones (`position_clean`, `year_clean`, `total_inches`, `state_clean`, `hs_clean`…). 2026-27 is the current season and still changing. **Conference** in the 2025-26 files was corrected on 2026-12-08 (`_prep/fix_conferences_2025_26.R` and `.py`; 567 rows, 42 schools, list in `_prep/conference_fixes_2025_26.csv`): the upstream team list still had the pre-2023 alignment (Texas in the Big 12, BYU in the WCC, UCLA in the Pac-12). **The other seasons' conference columns are still stale upstream.** | aggregates, filters, merging, census, GIS |
| `wbb_rosters_2025_26_raw.csv` | 15,876 | 2025-26 with **only the original scraped columns**, given website-style headers (`Team`, `NCAA ID`, `#`, `Pos.`, `Ht.`, `Yr.`, `Home State`…) so `clean_names()` has something to fix. Heights come in ~17 formats, including a scraping artifact (`Height5'9`). Messy on purpose: `Fr.`/`Freshman`/`Fy.`/`R-Fr.`; `G`/`Guard`/`PG`; `NY.`/`New York`/`Calif`/`Ill`; heights like `5'10"`. | data cleaning I & II, OpenRefine |
| `wbb_teams.csv` | 1,100 | Team, NCAA id, state, conference (2025-26 alignment, same fix as above), division | joins throughout |
| `wbb_player_seasons.csv` | 98,598 | One row per player-season with a persistent `wbb_id`, which makes it possible to follow transfers across seasons | merging |
| `wbb_coaches.csv` | 12,741 | Coaching career histories (title, team, start/end year, gender) | merging, filters (optional) |
| `wbb_high_school_mapping.csv` | — | Raw → standardized high school names. This is the answer key for the OpenRefine exercise. | open-refine |

## Game and season stats
Copied from `~/code/SportsDataTextbook/data` (Sports Reference / NCAA). **These cover the 2024-25 season**, one year behind the 2025-26 rosters. Pull 2025-26 versions before the semester if chapters will join stats to rosters.

| File | Notes | Planned chapters |
|---|---|---|
| `wbblogs25.csv` | WBB team game logs, 2024-25 (11,467 games) | dates, mutating, basic stats |
| `logs25.csv` | MBB team game logs, 2024-25 | dates, mutating (comparison) |
| `wbbstats25.csv` | WBB season team stats, 2024-25 | basic stats, viz scatterplot |
| `stats25.csv` | MBB season team stats, 2024-25 | basic stats |
| `wbb_players25.csv` | WBB player season stats, 2024-25 | aggregates (optional), z-scores |
| `attendance.csv` | FBS football home attendance by school, 2013–2024 (wide) | mutating (pct change), viz line chart, Datawrapper |
| `footballlogs24.csv` | CFB team game logs, 2024 | optional |

## Money and power
| File | Rows | Notes | Planned chapters |
|---|---|---|---|
| `md_sports_payments.csv` | 3,295 | Subset of `State_of_Maryland_Payments_Data__FY2008_to_FY2024_20260122.csv.zip`: every payment by the Maryland Stadium Authority (including capital projects), plus payments from any agency to vendors matching teams, racing, stadiums and athletic associations (Ravens, Orioles, Jockey Club, Prince George's Racing Ventures, Naval Academy Athletic Association, Aramark Sports…). Original columns kept as-is, so the data smells (text dates, inconsistent vendor names like `M & T BANK` / `M&T BANK`) are still there. | data cleaning I, OpenRefine, mutating |

| `md_sports_expenditures.csv` | 306 | Subset of `maryland_expenses.csv` (Maryland campaign expenditures, 2021–22): payments whose payee name matches sports keywords (golf, country club, booster, team names, youth leagues, Orioles, IronBirds, Blue Crabs…), excluding payments to individuals. Payee names are inconsistently capitalized. A few keyword false positives were kept on purpose as discussion material (El Golfo Restaurant, NCHS Music Boosters). Dates are m/d/y text. | pre_lab/lab 02 (filters, dates, mutating), workingwithdates |

## Added 2026-11-21 (Phase 0 prep)
Scripts that rebuild these files live in `_prep/`. Raw downloads go in `_prep/raw/`.

### Season stats matching the 2025-26 rosters
| File | Notes | Planned chapters |
|---|---|---|
| `wbbstats18.csv` … `wbbstats24.csv`, `wbbstats26.csv` | WBB season team stats, copied from `~/code/womens-college-basketball/data/`. With the existing `wbbstats25.csv`, they form a 2017-18 to 2025-26 time series. The repo's `wbbstats25.csv` has since been updated, but the copy here was left alone because chapters already use it. | ggplot line chart, basic stats, Datawrapper |
| `wbb_players26.csv` | WBB player season stats, 2025-26 (4,690 players). Copied from the repo's `players26.csv`. | merging (anti-join), z-scores |

### Maryland sports wagering (`_prep/md_wagering_download.R`, `_prep/md_wagering_parse.R`)
Source: Maryland Lottery and Gaming monthly sports wagering workbooks, mdgaming.com. The index pages are behind Cloudflare, so the download script guesses each month's `wp-content/uploads/` URL.
| File | Notes | Planned chapters |
|---|---|---|
| `md_wagering_2022_11.csv` … `md_wagering_2026_10.csv` | 47 monthly files with identical columns: month, channel (retail/mobile), licensee, handle, prizes_paid, hold_pct, promo_play, other_deductions, taxable_win, contribution, expired_prizes. **January 2024 is missing** because no URL variant worked. Licensee names drift over time (e.g., `Live! Casino and Hotel` → `Live! Casino`, `(M)` suffixes, `Long Shot's` splitting into `/ Betfred` and `/ Caesars` in Dec 2024). | merging (bind_rows, pivots), ggplot line chart |
| `md_wagering_by_sport.csv` | Statewide handle, payouts and hold by sport per month, June 2023 onward. Nov 2024 is missing (MLGCA did not publish it). July 2025 was published on a sheet named "Dashboard". | Datawrapper bar chart |
| `md_wagering_licensees.csv` | Hand-built lookup from reported name to standardized licensee, type and county. **County is filled only where certain (the six casinos, Canton Gaming locations).** The `needs_verification` column lists what still needs checking. | merging (joins, anti-join) |
| `md_wagering_licensee_names.csv` | Every reported name with first and last month and months reported | merging ("present every month") |
| `md_wagering_2022_2026.csv` | All 47 monthly files stacked (1,218 rows) by `_prep/md_wagering_combined.R`, with spreadsheet-style headers (`Hold %`, `Contributions to the State`) for `clean_names()` and `Month` as text ("November 2022") for `my()`. | ggplot line chart (lab_08) |
| `md_wagering_checks.csv` | Parsed licensee sums vs. the workbook's own totals. All 94 month-channel totals match. October 2026 matches the MLGCA press release. | — |
| `October-2026-Sports-Wagering-Data.xlsx` | One raw workbook for the optional `read_excel()` + `fill()` sidebar | merging |

### Geography
| File | Notes | Planned chapters |
|---|---|---|
| `wbb_hometowns_geocoded.csv` | 6,700 distinct U.S. hometowns from the 2025-26 rosters. 6,213 matched the 2024 Census Gazetteer (places, then county subdivisions); 487 were geocoded with ArcGIS. 6,683 have a county from TIGER 2023. **13 have `flag_state_mismatch`**, mostly upstream `state_clean` errors: "W VA" → VA, "SACRAMENTO, SC", "BETHESDA, MA". Fix those in the roster repo. | census, Datawrapper choropleth, GIS |
| `md_schools_wbb.csv` | 115 Maryland schools (NCES public and private school locations) with a 2025–26 roster match. Of 367 players with Maryland hometowns, 343 had a standardized high school entry and 249 matched a Maryland school. Players with out-of-state hometowns were excluded. Most unmatched schools are out of state (e.g., Archbishop Carroll in DC, Bishop Ireton in Virginia); the full list is in `_prep/raw/nces/md_unmatched_high_schools.csv`. | GIS (points, spatial join) |
| `labs/lab_12/data/pg_schools.csv` | 257 Prince George's County public and private schools: street address, sector, level (derived from the name), NCES locale and `wbb_players`, the number of 2025-26 college players matched to the school (50 players at 17 schools; McNamara and Seton have 10 each). No coordinates, so students geocode them. Replaces `pg_churches.csv`. The Census geocoder misses 18 schools, including Pallotti and Suitland; retrying with OSM leaves 4, and nothing lands outside the county. MPSSAA classification was not available, so sector and player counts serve as the categories. | lab_12 geocoding |
| `labs/lab_12/data/pg_schools_geocoded.csv` and `pg_schools_geocoded_osm.csv` | Paired backup files for the same 257 schools. The first contains the Census results and the second contains only the 18 addresses retried through OpenStreetMap Nominatim. Four remained unmatched. Use the two files together. | lab_12 geocoding |

### PDFs (`pdfs/`, extracted from the MPSSAA record books in `~/code/maryland-high-schools/pdfs/`)
| File | Notes | Planned chapters |
|---|---|---|
| `mpssaa_girls_indoor_track_honor_roll.pdf` | Winter book pp. 23–26. A clean single table: Year, Class, Champion—score, Coach, 2nd place, Coach, Site. Replaces the ASARB table. | pdfs.qmd, pre_lab_05 |
| `mpssaa_girls_basketball_champions_1996_2025.pdf` | Winter book p. 5. Four class columns side by side, with champion and score on one line and the coach on the next, plus COVID-cancellation rows and "OT" suffixes. The split-and-recombine exercise; replaces Census 11s0077. | pdfs.qmd, pre_lab_05 |
| `mpssaa_softball_champions_2007_2025.pdf` | Spring book p. 25. Same layout as girls basketball. For lab_05, replacing the UMD financial report, which would need an outside request. | lab_05, pre_lab_13 (LLM vs. Tabula) |
| `_prep/answer_keys/mpssaa_girls_basketball_1996_2025.csv` | Rows from the record-book parser's `championship_results.csv` (112 girls basketball), for checking extractions. The softball version (72 rows) is in the private answer key repo | — |

### Unit 5 Tabula exports (`_prep/pdf_tabula_emulate.py`)
Tabula isn't installed on the prep machine, so these CSVs were rebuilt the way Tabula's stream mode works: `pdftotext -bbox` word positions, with each word assigned to a column by its left edge. They keep Tabula's quirks (repeated header rows on each page, coach rows, COVID notes, tie lines with no year). If you re-export with real Tabula, check that the column count and row filters in the chapter still hold.

| File | What it is |
|---|---|
| `tabula-mpssaa_girls_indoor_track_honor_roll.csv` | Autodetected tables from all four pages, with headers (163 rows) |
| `tabula-mpssaa_girls_basketball_champions_1996_2025.csv` | Box around the data only, no headers (59 rows); cleans to 112 champions |
| `pdfs/mpssaa_softball_champions_1976_2006.pdf` | Spring record book p. 24, two tables (AA/A/B/C 1978-88, 4A-1A 1989-2006), for optional Tabula practice in lab_05 |
| `labs/lab_05/data/softball_champions_1978_2006.csv` | 116 finals from the earlier page, one per year and class, with scores, innings notes and runs for lab_05 Q4 |
| `_prep/answer_keys/tabula-mpssaa_softball_*.csv` | Instructor answer-key exports for lab_05 (72 + 116 champions = 188). Not tracked here; kept in the private answer key repo |
| `images/mpssaa_*.png` | Page renders for pdfs.qmd; `mpssaa_bb2.png` has the selection box drawn on it |

### Players by home state and county (`_prep/wbb_players_by_geo.R`)
For the Census chapter (Unit 7). 2025-26 U.S. players, all divisions. FIPS codes are stored as numbers on purpose (single-digit state codes lose their leading zero) so the `str_pad()` lesson carries over from the Religion Census files these replace.

| File | What it is | Rows |
|---|---|---|
| `wbb_players_by_state_2025_26.csv` | state_code, state_name, state_abbr, players, d1/d2/d3_players, players_in_state (play for a school in their home state). Includes DC and Puerto Rico | 54 |
| `wbb_players_by_county_2025_26.csv` | fips, county_name, state_name, state_abbr, players, d1_players, from `wbb_hometowns_geocoded.csv` (state-mismatch geocodes excluded). Counties with no identified hometown matches are absent, so Maryland has 366 players in 20 of 24 jurisdictions; Baltimore County is undercounted because "Baltimore" hometowns geocode to the city | 1,806 |

### Season averages (`_prep/wbb_season_averages.R`)
| File | What it is | Rows |
|---|---|---|
| `wbb_season_averages.csv` | Division I per-team-game averages by season from `wbbstats18–26`: season (text, "2017-18"), teams, games, points, 3-point attempts and percentage, turnovers, free-throw attempts per game | 9 |

### Datawrapper unit (`_prep/unit9_datawrapper.R`)
| File | What it is | Rows |
|---|---|---|
| `md_wagering_by_sport_fy2026.csv` | Statewide betting by sport, fiscal 2026 (July 2025–June 2026): Sport, Amount Wagered, Percent of All Bets, Amount Kept by Sportsbooks, Percent Kept. Parlays are 37% of bets and ~64% of what sportsbooks kept | 12 |
| `md_players_choropleth.csv` | FIPS, County Name, Players (2025-26, all divisions), Population (ACS 2023 5-year) for all 24 Maryland jurisdictions | 24 |
| `county_players_choropleth.csv` | Every U.S. county (ACS 2023, no Puerto Rico): fips (numeric, for `str_pad()`), state, county, players, population. 18 players from Puerto Rico and Guam are not included | 3,144 |
| `wbb_team_comparison_2025_26.csv` | Division I teams from `wbbstats26.csv` with 2025-26 conference, per-game stats, `three_point_pct` as text ("32.3%") and roster size, international players and average height. Le Moyne, Mercyhurst, New Haven and West Georgia (transitioning to D-I) are not included | 359 |

Team names: `_prep/wbb_team_name_xwalk_2025_26.csv` links roster team names to Sports Reference names (`stats_name`) with each team's 2025-26 conference.

### GIS unit (`_prep/unit10_gis.R`)
| File | What it is | Rows |
|---|---|---|
| `md_hs_players.csv` | `md_schools_wbb.csv` without coordinates (students connect schools to places by zip code) plus `county_fips`: nces_id, school, sector, street, city, zip, county, county_fips, locale_label, players. Zip codes that touch Prince George's County also catch 13 players from schools in four neighboring counties, which the chapter uses as a lesson about `st_intersects`. Filter schools by county and ZIP pieces by the county FIPS in characters 2–6 of `ZIPCODE2` before mapping | 115 |
| `md_players_by_hs_county.csv` | Players and schools by the county of the high school, with names spelled the way `str_to_title()` leaves the Census names ("Baltimore City"). 18 counties; the other 6 had no matched player | 18 |

The enrollment option in lab_10 Q3 uses `labs/lab_10/data/md_college_enrollment_2020.csv`. It groups the class of 2020 in `md_high_schools.csv` by public school system and joins county FIPS codes for all 24 jurisdictions. Each percentage is 100 times the total enrolled divided by total graduates.

### Pro sports campaign contributions (`_prep/fec_bulk_filter.sh`, `_prep/fec_pro_sports.R`)
FEC bulk individual-contribution files, 2016–2026 cycles. Rows were pre-filtered with ripgrep against `_prep/fec_patterns.txt` (team, former-team and league names) and then matched on the donor's EMPLOYER field. Conduit rows (ActBlue, WinRed) and memo entries are dropped. A bare nickname counts only when it is nearly the whole employer string ("LA LAKERS" yes, "CASTLE CO-PACKERS" no). A `not_teams` list removes fire departments, minor-league clubs and lookalike businesses. The bulk zips were deleted after filtering; `_prep/raw/fec/` keeps the filtered candidate rows and the committee and candidate masters (28 MB).

| File | What it is | Rows |
|---|---|---|
| `pro_sports_contribs.csv` | 2016–2026 reporting cycles, including 9,839 positive amounts of $200 or less. One row per record: cycle, contributor, city, state, zip (text, 5 digits), employer as reported, occupation, date, amount, cmte_id, transaction type, sub_id. About $48M in total | 19,770 |
| `pro_teams.csv` | Lookup from the employer string as reported to team, league, womens, team city and state. One team has many spellings; no employer string appears twice | 489 (163 teams + 7 leagues) |
| `pro_teams_list.csv` | One row per team in all seven leagues (185): team, league, womens, city, state. For the anti-join in merging.qmd (teams with no employee donors: 29, including 15 of 31 women's teams) | 185 |
| `fec_committees.csv` | Recipient committees: cmte_id, name, type, designation, party, linked candidate. Every contribution joins | 1,507 |

lab_06 Q5 finds name/state pairs associated with both parties (59, including Roger Goodell, Adam Silver and Jed York) in place of the planned team-owners overlap, so no `team_owners.csv` is needed. Notes for teaching: party is blank for most PACs and super PACs. One family (Houston Texans, about $12M) dominates the dollar totals, so count donors as well as dollars. WNBA and NWSL employers account for only about 170 contributions, which is the honest answer to "is women's-league giving different?" Unmatched spellings (typos such as "NEW YOEK METS") are left out on purpose, as anti-join material.

### Press conference transcripts (`_prep/asap_scrape.py`, `_prep/pressers_build.R`)
Transcripts © [ASAP Sports](https://www.asapsports.com/); credit them wherever the data is used. On 2026-12-08 we decided to bundle them for class use, following the precedent of the sermons corpus they replace. `asap_scrape.py` walks the basketball year pages for 2018–2026, keeps events with WOMEN plus NCAA or BIG TEN in the title and caches every page in `_prep/raw/asap/pages/` (about 3,300 pages, fetched 1.5 seconds apart). It writes `_prep/raw/asap/pressers_turns.csv`, with one row per answer; questions and the moderator are dropped. Rerunning it re-parses the cache without new requests. The `_prep/raw/asap/` folder is not tracked in git, so in a fresh clone the script fetches the pages again. Pages from 2018–2020 separate turns with `<br/>`, not `<p>`.

`pressers_build.R` drops the Division II and III finals. It assigns teams from the team header (mapped to stats-file names, e.g. "UConn Huskies" → "Connecticut"), by matching speakers to that season's `playersYY.csv`, and from the same speaker's team in the nearest season. "COACH MULKEY" labels are expanded to full names. A speaker's role is "player" if they match that season's players file, and "coach" if they are in `wbb_coaches.csv`, are labelled COACH, or appear in two or more seasons without being a player. Results come from the game logs (2017-18 through 2024-25: `wbblogs1825.csv`, `wbblogs25.csv`) joined on date and team, so only game-day answers get a result. For 2025-26 the only source is ASAP's score line, which appears on some postgame transcripts.

| File | What it is | Rows |
|---|---|---|
| `pressers.rds` (also in `pre_labs/pre_lab_11/data/`) | One row per answer: interview_id, date, season, round, event (NCAA Tournament / Big Ten Tournament), location, team, speaker, role, result (W/L), opponent, team_score, opponent_score, turn, text | 35,801 answers from 2,047 interviews |

Notes for teaching: coverage is uneven. Before 2022 ASAP covered only the Final Four and a few other sites, there was no NCAA tournament in 2020 and the 2021 tournament was a bubble, so 2018–2021 have about 600–2,500 answers per season, against 5,500–6,800 from 2022 on. 311 answers have no team; most come from surname-only coach labels such as "Coach McKeown". About 780 answers have the role "other": NCAA officials, assistants, and ASAP misspellings such as "Brenda Friese" and "Vic Shaeffer", which make good cleaning examples. Results come from the game logs (`wbblogs1825.csv`, `wbblogs25.csv` and, for 2025-26, `_prep/raw/wbblogs26_i.csv`), then from ASAP score lines; 15,905 answers have one, including 141 of the 307 interviews from 2025-26. Every game where both teams spoke has matching results (792 pairs). On 2026-12-08 a bug in the score-line matching was fixed: it had compared each score line with every team name in the data instead of the speaker's team, which could flip a result.

### Lab 11 backup recording

The instructor supplied *Maryland Men's Basketball Press Conference | Head Coach Buzz Williams | South Carolina* as an MP4. The [official Maryland box score](https://umterps.com/sports/mens-basketball/stats/2026-27/south-carolina/boxscore/22408) identifies the Dec. 19, 2026 game. `labs/lab_11/data/umd_postgame.m4a` contains the original AAC audio track without re-encoding. `umd_postgame.txt` is Whisper's unedited English transcript (large-v3-turbo, plain text). It includes questions and answers without speaker labels. Verify quotes against the audio. This backup is separate from the women's tournament data used in Pre-lab 11.

### Scraping unit (`rvest.qmd`, `pre_lab_12`)
Both scrape live pages, so their results change over time. The chapter reads the table on the umterps.com women's basketball news archive (<https://umterps.com/sports/womens-basketball/archives>; about 33 rows, roughly the last month, because the season filter runs in JavaScript) with `html_table()`. It also reads the MPSSAA news page (<https://www.mpssaa.org/news/>, `h3.archive-card-title`) and splits year and sport out of each story URL. robots.txt allows both pages; umterps blocks only /common/, /images/ and /documents/. pre_lab_12 walks the archive's `<tr>` rows to get the links, then fetches each story's `.story-page__content__body`, pausing 1 second between requests.

| File | What it is | Rows |
|---|---|---|
| `wbb_releases.csv` | Output of the pre_lab_12 scrape on 2026-12-08: date, title, link, url, text, for Maryland women's basketball stories from Nov. 5 to Dec. 7, 2026 (previews, recaps, honors). One story has no text. Copied into `pre_lab_13/data/` (structured extraction from the Towson recap) and `pre_lab_14/data/` (`mall::llm_extract` of final scores from the 8 recaps; it replaces `emails.csv`) | 27 |

The screenshots in `images/rvest1-4.png` (chapter) and `pre_labs/pre_lab_12/images/rvest1-2.png` still show the old courts and UMC pages and need to be retaken.

### AI unit (`ai_and_llms.qmd`, `pre_lab_13`, `pre_lab_14`)
No new data files. The wedding-announcement and House job-listing examples now use two real umterps.com releases from the scrape: the Nunu Agara "Terp of the Week" release (with week and season averages, an easy thing to mix up) and the opening of the UConn game preview. The text is lightly cleaned, because the scrape ran some words together. pre_lab_13's PDF exercise reuses the Unit 5 MPSSAA girls basketball champions PDF and its Tabula CSV, both copied into the folder, so students can compare the LLM's Class 4A extraction with Tabula's year by year. Tabula's own 2020–2021 rows are wrong, which is part of the lesson. The vision task uses `pre_lab_14/images/mpssaa_champions.png`, page 1 of that PDF rendered with `pdftoppm`. The LLM calls were not run during prep (they need API keys); the non-LLM code was tested. On 2026-12-23 the Groq model in `ai_and_llms.qmd` and `pre_lab_14` was changed to `qwen/qwen3.8-27b`, because Groq had retired the Llama models. The calls use `axolotr::ask_groq()`, since `axolotr::ask()` picks the provider from the model name and rejects Qwen.

### Basic stats (`_prep/basicstats_data.R`)
| File | What it is | Rows |
|---|---|---|
| `wbb_team_stats_2025_26.csv` | One row per Division I team, calculated from `wbbstats26.csv`: team, conference (from `_prep/wbb_team_name_xwalk_2025_26.csv`, plus fixes for 7 name mismatches and 4 teams missing from the crosswalk), win_pct, three_point_rate (3PA as % of FGA), turnovers_per_game, assists_per_game, power_conference (ACC, Big 12, Big Ten, SEC = "Power", 68 teams). Replaces `regression_data.csv` in `basicstats.qmd` | 363 |

Results the chapter relies on: r(turnovers, win%) = -0.62, p < 2.2e-16; r(3-point rate, win%) = 0.07, p = 0.18; r(assists, turnovers) = -0.45. Power vs. other t-tests: 3-point rate 33.1 vs. 34.2, p = 0.14; turnovers 15.1 vs. 16.4, p = 1.1e-07.

### Tooling
- `_prep/build_bundles.sh [folders...]` rebuilds `<folder>/<folder>.zip` for pre_labs and labs, leaving out `__MACOSX`, `.DS_Store`, old zips and `student.*` files.

## Retired
On 2026-12-08 (Phase 2), files used only by the Religion Edition were moved to `_prep/retired/`. On 2026-12-23 that folder was removed: 80 files, including the clergy, church payment, religion census and sermon data and the old `student` files. It was also purged from this repo's git history that day, along with the lab answer keys and the cached ASAP Sports pages.

Removed on 2026-12-09: the unused non-sports files that had been left in place here (`churches_md.csv` and `eo_md.csv` with the instructor file `prep.qmd`, county voters, WinRed, `md_contribs.csv.zip`, population estimates, foreclosures, the 2020 county JSON and the water shapefile), along with `reverse_engineering/` and the old spreadsheet, GSS and earthquake chapters. They were purged from git history on 2026-12-23. `attendance.csv` stays as sports data, and `maryland_expenses.csv` stays as the source of `md_sports_expenditures.csv`.

## Still to collect
- **A clean 2025-26 game log for students.** `_prep/raw/wbblogs26_i.csv` (11,294 rows, 2025-10-29 to 2026-04-12, same columns as `wbblogs25.csv`) has upstream bugs in wbb-game-data: some schools' games are filed under another school's name (Eastern Washington's under Gonzaga, Albany's under Boston; nine names have 42–101 games), 18 pairs of rows have a team playing itself, three Tulsa-UAB softball games are mixed in, several teams are missing or nearly so (Hartford 12 rows, Incarnate Word 4), and `GameType` labels conference-tournament and NCAA games as regular season. `pressers_build.R` uses it after dropping the bad rows, but it isn't in `data/` until the names are fixed upstream.
- **January 2024 wagering workbook**: find it through its press release in a browser.
- Optional: EADA (Title IX) extract.
