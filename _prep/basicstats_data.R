# Build data/wbb_team_stats_2025_26.csv for basicstats.qmd (correlation, cor.test, t-test).
#
# One row per Division I team for the 2025-26 season, from data/wbbstats26.csv (season
# totals), with conferences from _prep/wbb_team_name_xwalk_2025_26.csv.
# Run from the book root: Rscript _prep/basicstats_data.R

library(tidyverse)

stats <- read_csv("data/wbbstats26.csv", show_col_types = FALSE) |>
  mutate(stats_key = str_replace_all(School, "–", "-"))   # en dashes -> hyphens

xwalk <- read_csv("_prep/wbb_team_name_xwalk_2025_26.csv", show_col_types = FALSE) |>
  distinct(stats_name, conference)

# stats-file names that differ from the crosswalk's stats_name
fixes <- c("UMBC" = "Maryland-Baltimore County", "McNeese" = "McNeese State",
           "Prairie View A&M" = "Prairie View", "Saint Mary's" = "Saint Mary's (CA)",
           "TAMUCC" = "Texas A&M-Corpus Christi", "Texas Christian" = "TCU",
           "Louisiana-Monroe" = "Louisiana-Monroe")
# teams new to Division I or missing from the crosswalk
extra <- tribble(
  ~stats_key,     ~conference,
  "Le Moyne",     "NEC",
  "Mercyhurst",   "NEC",
  "New Haven",    "NEC",
  "West Georgia", "ASUN")

power <- c("SEC", "Big Ten", "ACC", "Big 12")

teams <- stats |>
  mutate(stats_name = coalesce(fixes[stats_key], stats_key)) |>
  left_join(xwalk, by = "stats_name") |>
  rows_update(extra, by = "stats_key", unmatched = "ignore") |>
  transmute(
    team = School,
    conference,
    win_pct = WinPct,
    three_point_rate = round(ThreePointAttempts / FieldGoalsAttempted * 100, 1),
    turnovers_per_game = round(Turnovers / Games, 1),
    assists_per_game = round(Assists / Games, 1),
    power_conference = if_else(conference %in% power, "Power", "Other")
  )

stopifnot(!any(is.na(teams$conference)))
write_csv(teams, "data/wbb_team_stats_2025_26.csv")
count(teams, power_conference) |> print()
