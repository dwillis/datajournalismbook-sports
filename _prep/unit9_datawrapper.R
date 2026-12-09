# Data for the Datawrapper unit (visualizing-for-publication, pre_lab_09, lab_09).
suppressMessages({library(tidyverse); library(tidycensus)})

# 1. Maryland betting by sport, fiscal year 2026 (July 2025-June 2026), for the bar chart
read_csv("data/md_wagering_by_sport.csv", show_col_types = FALSE) |>
  filter(month >= as.Date("2025-07-01"), month <= as.Date("2026-06-01"), sport != "Total") |>
  group_by(Sport = sport) |>
  summarize(wagered = sum(total_wagered), kept = sum(hold)) |>
  mutate(`Amount Wagered` = round(wagered), `Percent of All Bets` = round(wagered / sum(wagered) * 100, 1),
         `Amount Kept by Sportsbooks` = round(kept), `Percent Kept` = round(kept / wagered * 100, 1)) |>
  select(-wagered, -kept) |>
  arrange(Sport) |>
  write_csv("data/md_wagering_by_sport_fy2026.csv")

# 2. Maryland counties: players (all divisions) and population, for the choropleth
pop <- get_acs(geography = "county", variables = "B01003_001", year = 2023) |>
  filter(!str_starts(GEOID, "72")) |>
  transmute(fips = as.numeric(GEOID), population = estimate,
            county = str_remove(NAME, ",.*$"), state = str_remove(NAME, "^.*, "))
players <- read_csv("data/wbb_players_by_county_2025_26.csv", show_col_types = FALSE)
counties <- pop |> left_join(players |> select(fips, players), join_by(fips)) |>
  mutate(players = replace_na(players, 0))
counties |> filter(state == "Maryland") |>
  transmute(FIPS = fips, `County Name` = county, Players = players, Population = population) |>
  write_csv("data/md_players_choropleth.csv")

# 3. Every U.S. county, for the lab's national choropleth (FIPS left numeric for str_pad)
counties |> select(fips, state, county, players, population) |> arrange(fips) |>
  write_csv("data/county_players_choropleth.csv")

# 4. Division I team comparison, 2025-26: season stats plus roster makeup
xwalk <- read_csv("_prep/wbb_team_name_xwalk_2025_26.csv", show_col_types = FALSE)
rosters <- read_csv("data/wbb_rosters_2025_26.csv", show_col_types = FALSE) |>
  group_by(team) |>
  summarize(roster_size = n(), international_players = sum(country_clean != "USA", na.rm = TRUE),
            avg_height_inches = round(mean(total_inches, na.rm = TRUE), 1))
read_csv("data/wbbstats26.csv", show_col_types = FALSE) |>
  mutate(School = str_replace_all(School, "–", "-") |>
           recode("UMBC" = "Maryland-Baltimore County", "Prairie View A&M" = "Prairie View",
                  "Texas Christian" = "TCU", "TAMUCC" = "Texas A&M-Corpus Christi",
                  "Saint Mary's" = "Saint Mary's (CA)", "McNeese" = "McNeese State",
                  "Louisiana-Monroe" = "Louisiana-Monroe")) |>
  inner_join(xwalk, join_by(School == stats_name)) |>
  left_join(rosters, join_by(team)) |>
  transmute(team = School, conference, games = Games, wins = OverallWins, losses = OverallLosses,
            win_pct = WinPct,
            points_per_game = round(ForPoints / Games, 1), opp_points_per_game = round(OppPoints / Games, 1),
            three_point_pct = paste0(round(ThreePointPct * 100, 1), "%"),
            three_point_attempts_per_game = round(ThreePointAttempts / Games, 1),
            turnovers_per_game = round(Turnovers / Games, 1),
            roster_size, international_players, avg_height_inches) |>
  arrange(team) |>
  write_csv("data/wbb_team_comparison_2025_26.csv")
