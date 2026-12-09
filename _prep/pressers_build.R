# Build pressers.rds for Unit 11 (text analysis) from the ASAP Sports scrape.
#
# Input:  _prep/raw/asap/pressers_turns.csv (from _prep/asap_scrape.py), one row per answer
# Output: pre_labs/pre_lab_11/data/pressers.rds and data/pressers.rds
#
# Each row is one answer by one speaker in a press conference at the NCAA Division I
# women's tournament or the Big Ten women's tournament, 2018-2026. Questions and the
# moderator are dropped. Transcripts are (c) ASAP Sports; credit them.
#
# Team and role come from matching speakers to the season's player stats files
# (~/code/womens-college-basketball/data/playersYY.csv) and to data/wbb_coaches.csv.
# Results come from game logs (2018-2025) and from the score line ASAP prints at the
# top of some postgame transcripts (the only source for 2026).
#
# Run from the book root: Rscript _prep/pressers_build.R

suppressMessages({library(tidyverse); library(lubridate)})

wbb_dir <- "~/code/womens-college-basketball/data"
logs_dir <- "~/code/dwillis.github.io/docs/sports-data-files"

turns <- read_csv("_prep/raw/asap/pressers_turns.csv", show_col_types = FALSE,
                  col_types = cols(.default = "c")) |>
  filter(!str_detect(event, "DIVISION II")) |>              # drops D-II and D-III finals
  mutate(date = mdy(date),
         season_end = if_else(month(date) >= 8, year(date) + 1, year(date)),
         coach_label = str_detect(speaker, "^COACH "),         # "COACH MULKEY", "COACH KIM MULKEY"
         name_key = str_to_upper(str_squish(str_remove(speaker, "^COACH "))),
         team_header = na_if(team_header, ""))

# --- players: name -> team, by season (drop names shared by two players that season)
players <- map_dfr(18:26, \(y) read_csv(file.path(wbb_dir, sprintf("players%02d.csv", y)),
                                        show_col_types = FALSE, col_select = c(Team, Player)) |>
                     mutate(season_end = 2000 + y)) |>
  mutate(name_key = str_to_upper(str_squish(Player))) |>
  distinct(season_end, name_key, Team) |>
  add_count(season_end, name_key) |> filter(n == 1) |> select(-n)

turns <- turns |>
  left_join(players |> rename(player_team = Team), by = c("season_end", "name_key"))

# --- team header ("UConn Huskies") -> stats-file team name ("Connecticut"), by majority of its players
header_map <- turns |>
  filter(!is.na(team_header), !is.na(player_team)) |>
  count(team_header, player_team) |>
  slice_max(n, n = 1, with_ties = FALSE, by = team_header) |>
  select(team_header, header_team = player_team)

turns <- turns |> left_join(header_map, by = "team_header") |>
  mutate(team = coalesce(header_team, player_team))

# --- speakers without a team yet (mostly coaches in 2018-2021 transcripts, which have no team header):
# use the team they were matched to elsewhere that season, then in the nearest season
speaker_seasons <- turns |> filter(!is.na(team)) |>
  count(name_key, season_end, team) |>
  slice_max(n, n = 1, with_ties = FALSE, by = c(name_key, season_end)) |>
  select(name_key, known_season = season_end, known_team = team)

nearest <- turns |> filter(is.na(team)) |> distinct(name_key, season_end) |>
  inner_join(speaker_seasons, by = "name_key", relationship = "many-to-many") |>
  slice_min(abs(known_season - season_end), n = 1, with_ties = FALSE, by = c(name_key, season_end)) |>
  select(name_key, season_end, known_team)

turns <- turns |> left_join(nearest, by = c("name_key", "season_end")) |>
  mutate(team = coalesce(team, known_team))

# --- still missing: fill from the other speakers in the same interview (one team per interview)
interview_team <- turns |> filter(!is.na(team)) |> count(interview_id, team) |>
  slice_max(n, n = 1, with_ties = FALSE, by = interview_id) |> select(interview_id, interview_team = team)
turns <- turns |> left_join(interview_team, by = "interview_id") |>
  mutate(team = coalesce(team, interview_team))

# --- "COACH MOORE" -> the full name of the speaker with that last name on that team, if there is one
full_names <- turns |> filter(!is.na(team), str_detect(name_key, " ")) |>
  distinct(team, name_key) |> mutate(last = word(name_key, -1))
surname_only <- turns |> filter(coach_label, !str_detect(name_key, " "), !is.na(team)) |>
  distinct(team, name_key) |>
  inner_join(full_names, by = c("team", "name_key" = "last"), suffix = c("", "_full")) |>
  add_count(team, name_key) |> filter(n == 1) |> select(team, name_key, full = name_key_full)
turns <- turns |> left_join(surname_only, by = c("team", "name_key")) |>
  mutate(name_key = coalesce(full, name_key))

# --- role
coaches <- read_csv("data/wbb_coaches.csv", show_col_types = FALSE) |>
  transmute(name_key = str_to_upper(str_squish(coach)), position = position_title_standardized) |>
  distinct(name_key, .keep_all = TRUE)
ever_player <- players |> distinct(name_key)
coach_names <- turns |> filter(coach_label) |> distinct(name_key) |> pull()
multi_season <- turns |> filter(is.na(player_team)) |> distinct(name_key, season_end) |>
  count(name_key) |> filter(n >= 2) |> pull(name_key)

turns <- turns |>
  left_join(coaches, by = "name_key") |>
  mutate(role = case_when(
    !is.na(player_team) ~ "player",
    !is.na(position) | name_key %in% coach_names ~ "coach",
    name_key %in% ever_player$name_key ~ "player",
    name_key %in% multi_season ~ "coach",       # long-tenured coaches missing from the coaches file
    TRUE ~ "other"))

# --- results: game logs (2017-18 through 2025-26 seasons)
# The 2025-26 log (_prep/raw/wbblogs26_i.csv, from wbb-game-data) has naming bugs upstream: some
# schools' games are filed under another school's name (e.g., Eastern Washington's under Gonzaga,
# Albany's under Boston), some rows have a team playing itself, and three Tulsa-UAB softball games
# are mixed in. Drop those rows and every row for the inflated names before joining.
logs26 <- read_csv("_prep/raw/wbblogs26_i.csv", show_col_types = FALSE, col_types = cols(.default = "c")) |>
  filter(Team != Opponent, !is.na(TeamFGA)) |>
  add_count(Team, name = "games") |>
  filter(games <= 45) |>
  select(-games)
logs <- bind_rows(
  read_csv(file.path(logs_dir, "wbblogs1825.csv"), show_col_types = FALSE, col_types = cols(.default = "c")),
  read_csv(file.path(logs_dir, "wbblogs25.csv"), show_col_types = FALSE, col_types = cols(.default = "c")),
  logs26) |>
  transmute(date = ymd(Date), team = Team, opponent = Opponent, result = str_sub(W_L, 1, 1),   # "W (1 OT)" -> "W"
            team_score = as.integer(TeamScore), opponent_score = as.integer(OpponentScore)) |>
  filter(!is.na(team)) |>
  distinct(date, team, .keep_all = TRUE)

turns <- turns |> left_join(logs, by = c("date", "team"))

# --- results from ASAP score lines ("Notre Dame - 61, Mississippi State - 58"), which cover 2026
aliases <- c("Connecticut" = "UConn", "Louisiana State" = "LSU", "Southern California" = "USC",
             "Mississippi" = "Ole Miss", "North Carolina State" = "NC State", "Texas Christian" = "TCU",
             "Brigham Young" = "BYU", "Central Florida" = "UCF")
norm <- function(x) str_to_lower(str_remove_all(x, "[^A-Za-z ]")) |> str_squish()
score <- turns |> filter(!is.na(score_line), !is.na(team)) |> distinct(interview_id, team, score_line) |>
  mutate(m = str_match(score_line, "^(.+?) - (\\d+), (.+?) - (\\d+)$"),
         t1 = m[, 2], s1 = as.integer(m[, 3]), t2 = m[, 4], s2 = as.integer(m[, 5]),
         short = coalesce(aliases[team], team),
         first = norm(t1) == norm(team) | norm(t1) == norm(short) | str_starts(norm(t1), norm(short)),   # row by row
         second = norm(t2) == norm(team) | norm(t2) == norm(short) | str_starts(norm(t2), norm(short)),
         sl_opponent = case_when(first ~ t2, second ~ t1),
         sl_team_score = case_when(first ~ s1, second ~ s2),
         sl_opponent_score = case_when(first ~ s2, second ~ s1),
         sl_result = if_else(sl_team_score > sl_opponent_score, "W", "L")) |>
  filter(xor(first, second)) |>
  select(interview_id, team, starts_with("sl_"))

turns <- turns |> left_join(score, by = c("interview_id", "team")) |>
  mutate(result = coalesce(result, sl_result), opponent = coalesce(opponent, sl_opponent),
         team_score = coalesce(team_score, sl_team_score),
         opponent_score = coalesce(opponent_score, sl_opponent_score))

# --- tidy output
round_of <- function(e) case_when(
  str_detect(e, "FIRST FOUR") ~ "First Four",
  str_detect(e, "FIRST ROUND|1ST AND 2ND") ~ "First/Second Round",
  str_detect(e, "SECOND ROUND") ~ "First/Second Round",
  str_detect(e, "REGIONAL") ~ "Regional",
  str_detect(e, "FINAL FOUR") ~ "Final Four",
  TRUE ~ NA_character_)

pressers <- turns |>
  transmute(
    interview_id = as.integer(interview_id),
    date,
    season = paste0(season_end - 1, "-", str_sub(season_end, 3, 4)),
    round = round_of(event),
    event = if_else(str_detect(event, "BIG TEN"), "Big Ten Tournament", "NCAA Tournament"),
    location,
    team,
    speaker = str_to_title(name_key) |> str_replace_all("\\bMc(\\w)", \(x) paste0("Mc", str_to_upper(str_sub(x, 3, 3)))),
    role,
    result,
    opponent,
    team_score,
    opponent_score,
    turn = as.integer(turn),
    text = str_squish(str_replace_all(text, "\n", " "))) |>
  arrange(date, interview_id, turn)

cat("rows:", nrow(pressers), " interviews:", n_distinct(pressers$interview_id), "\n")
cat("missing team:", sum(is.na(pressers$team)), " with result:", sum(!is.na(pressers$result)), "\n")
print(count(pressers, season, event))
print(count(pressers, role))

dir.create("pre_labs/pre_lab_11/data", showWarnings = FALSE)
write_rds(pressers, "pre_labs/pre_lab_11/data/pressers.rds", compress = "xz")
write_rds(pressers, "data/pressers.rds", compress = "xz")
