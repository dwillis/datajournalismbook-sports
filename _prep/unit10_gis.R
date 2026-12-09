# Data for the GIS unit (geographic-basics, pre_lab_10, lab_10).
suppressMessages({library(tidyverse); library(tidycensus)})
schools <- read_csv("data/md_schools_wbb.csv", col_types = cols(.default = "c")) |>
  mutate(players = as.integer(players))
fips <- get_acs(geography = "county", variables = "B01003_001", state = "MD", year = 2023) |>
  transmute(county_fips = GEOID, county = str_remove(NAME, ", Maryland"))

# 1. Schools with players, no coordinates: students connect them to places by zip code
schools |>
  left_join(fips, join_by(county)) |>
  select(nces_id, school, sector, street, city, zip, county, county_fips, locale_label, players) |>
  arrange(county, school) |>
  write_csv("data/md_hs_players.csv")

# 2. Players by the county of their high school, with names spelled the way
#    str_to_title() leaves the Census names ("Baltimore City", "Prince George's County")
schools |>
  group_by(`County Name` = str_to_title(county)) |>
  summarize(Players = sum(players), Schools = n()) |>
  write_csv("data/md_players_by_hs_county.csv")

