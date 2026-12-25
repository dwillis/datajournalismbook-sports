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

# 3. Enrollment option for Lab 10. Weight schools by their graduating class.
enrollment_by_county <- read_csv("data/md_high_schools.csv", show_col_types = FALSE) |>
  filter(cohort_year == "2019-20") |>
  group_by(local_school_system) |>
  summarize(graduates = sum(high_school_graduates), enrolled = sum(enrollment)) |>
  mutate(county = case_when(
    local_school_system == "Baltimore City" ~ "Baltimore city",
    local_school_system == "Baltimore County" ~ "Baltimore County",
    TRUE ~ paste0(local_school_system, " County")
  )) |>
  left_join(fips, by = "county", relationship = "one-to-one") |>
  select(county_fips, county, graduates, enrolled) |>
  mutate(pct_college = 100 * enrolled / graduates) |>
  arrange(county_fips)
stopifnot(nrow(enrollment_by_county) == 24, !anyNA(enrollment_by_county),
          all(between(enrollment_by_county$pct_college, 0, 100)))
write_csv(enrollment_by_county, "labs/lab_10/data/md_college_enrollment_2020.csv")

