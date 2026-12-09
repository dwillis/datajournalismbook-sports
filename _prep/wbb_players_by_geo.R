# Women's college basketball players (2025-26 rosters, all divisions) counted by
# home state and home county, for the Census chapter (Unit 7) joins.
#
# Outputs (data/):
#   wbb_players_by_state_2025_26.csv   state_code (FIPS, stored as a number, so
#       single-digit codes lose their leading zero, like the Religion Census file
#       this replaces), state_name, state_abbr, players, d1/d2/d3 players,
#       players_in_state (play for a school in their home state)
#   wbb_players_by_county_2025_26.csv  fips (5-digit county FIPS, numeric),
#       county_name, state_name, state_abbr, players, d1_players
# Only U.S. players with a state are counted; county comes from
# data/wbb_hometowns_geocoded.csv (_prep/wbb_hometowns_geocode.R).
library(tidyverse)
library(tidycensus)

rosters <- read_csv("data/wbb_rosters_2025_26.csv", guess_max = 20000, show_col_types = FALSE) |>
  filter(country_clean == "USA", !is.na(state_clean))

states <- fips_codes |> distinct(state_abbr = state, state_code, state_name)

by_state <- rosters |>
  group_by(state_abbr = state_clean) |>
  summarise(players = n(),
            d1_players = sum(division == "I"),
            d2_players = sum(division == "II"),
            d3_players = sum(division == "III"),
            players_in_state = sum(team_state == state_clean, na.rm = TRUE),
            .groups = "drop") |>
  inner_join(states, join_by(state_abbr)) |>
  mutate(state_code = as.numeric(state_code)) |>
  select(state_code, state_name, state_abbr, everything()) |>
  arrange(state_code)
write_csv(by_state, "data/wbb_players_by_state_2025_26.csv")

geo <- read_csv("data/wbb_hometowns_geocoded.csv", show_col_types = FALSE) |>
  filter(!flag_state_mismatch, !is.na(county_fips)) |>
  select(hometown_clean, state, county_fips, county_name)

by_county <- rosters |>
  inner_join(geo, join_by(hometown_clean, state_clean == state)) |>
  group_by(fips = county_fips, county_name, state_abbr = state_clean) |>
  summarise(players = n(), d1_players = sum(division == "I"), .groups = "drop") |>
  left_join(states |> select(state_abbr, state_name), join_by(state_abbr)) |>
  mutate(fips = as.numeric(fips)) |>
  select(fips, county_name, state_name, state_abbr, players, d1_players) |>
  arrange(fips)
write_csv(by_county, "data/wbb_players_by_county_2025_26.csv")

message("States: ", nrow(by_state), " (", sum(by_state$players), " players); counties: ",
        nrow(by_county), " (", sum(by_county$players), " players)")
