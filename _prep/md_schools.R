# Maryland school locations (NCES EDGE, via the NCES-hosted ArcGIS services)
# joined to the high schools of 2025-26 women's college basketball players.
#
# Outputs:
#   _prep/raw/nces/md_public_schools.csv, md_private_schools.csv  (raw pulls)
#   data/md_schools_wbb.csv     one row per Maryland school with >= 1 player:
#                               school, city, county, lat, lon, players
#   labs/lab_12/data/pg_schools.csv   Prince George's County public and private
#                               schools with street addresses, sector, level, NCES
#                               locale and wbb_players (2025-26 college players from the
#                               school; no coordinates: students geocode them)
library(tidyverse)
library(httr)
library(jsonlite)

raw_dir <- "_prep/raw/nces"
dir.create(raw_dir, showWarnings = FALSE, recursive = TRUE)

pull_nces <- function(service) {
  url <- sprintf("https://services1.arcgis.com/Ua5sjt3LWTPigjyD/arcgis/rest/services/%s/FeatureServer/0/query", service)
  out <- list(); offset <- 0
  repeat {
    r <- GET(url, query = list(where = "STATE='MD'", outFields = "*", f = "json",
                               resultOffset = offset, resultRecordCount = 1000,
                               returnGeometry = "false"), timeout(60))
    j <- fromJSON(content(r, "text", encoding = "UTF-8"))
    if (length(j$features) == 0) break
    out[[length(out) + 1]] <- as_tibble(j$features$attributes)
    if (!isTRUE(j$exceededTransferLimit)) break
    offset <- offset + 1000
  }
  bind_rows(out)
}

cached <- function(service, file) {
  path <- file.path(raw_dir, file)
  if (file.exists(path)) return(read_csv(path, col_types = cols(.default = "c")) |>
                                  mutate(across(c(LAT, LON), as.numeric)))
  d <- pull_nces(service) |> mutate(across(everything(), as.character))
  write_csv(d, path)
  mutate(d, across(c(LAT, LON), as.numeric))
}
pub <- cached("Public_School_Locations_Current", "md_public_schools.csv")
priv <- cached("Private_School_Locations_Current", "md_private_schools.csv")

# NCES locale codes -> labels
locale_labels <- c(`11` = "City: Large", `12` = "City: Midsize", `13` = "City: Small",
                   `21` = "Suburb: Large", `22` = "Suburb: Midsize", `23` = "Suburb: Small",
                   `31` = "Town: Fringe", `32` = "Town: Distant", `33` = "Town: Remote",
                   `41` = "Rural: Fringe", `42` = "Rural: Distant", `43` = "Rural: Remote")

schools <- bind_rows(
  pub |> transmute(nces_id = NCESSCH, school = NAME, street = STREET, city = CITY,
                   zip = ZIP, county = NMCNTY, locale = LOCALE, lat = LAT, lon = LON,
                   sector = "public"),
  priv |> transmute(nces_id = PPIN, school = NAME, street = STREET, city = CITY,
                    zip = ZIP, county = NMCNTY, locale = LOCALE,
                    lat = LAT, lon = LON, sector = "private")
) |>
  mutate(locale_label = unname(locale_labels[as.character(locale)]))

# Match roster high schools to NCES names: normalize both sides
norm <- function(x) {
  x |> str_to_upper() |>
    str_replace_all("&", " AND ") |>
    str_replace_all("\\bST\\.?\\b", "SAINT") |>
    str_remove_all("[^A-Z ]") |>
    str_remove_all("\\b(HIGH SCHOOL|HIGH|HS|SCHOOL|SENIOR|SR|THE|ACADEMY|PREPARATORY|PREP)\\b") |>
    str_squish()
}

# Roster spellings that the normalizer can't reconcile with NCES names
aliases <- c(
  "Poly" = "Baltimore Polytechnic Institute",
  "Baltimore Poly" = "Baltimore Polytechnic Institute",
  "Baltimore Poytechnic Institute" = "Baltimore Polytechnic Institute",
  "Bethesda Chevy Chase" = "Bethesda-Chevy Chase High",
  "Charles H. Flowers HS" = "Charles Herbert Flowers High",
  "Cambridge South Dorchester" = "Cambridge-South Dorchester High School",
  "Decatur HS" = "Stephen Decatur High"
)

md_players <- read_csv("data/wbb_rosters_2025_26.csv", guess_max = 20000, show_col_types = FALSE) |>
  filter(state_clean == "MD", country_clean == "USA", !is.na(high_school_standardized)) |>
  mutate(hs = recode(str_squish(high_school_standardized), !!!aliases),
         key = norm(hs),
         town = str_to_upper(str_trim(str_remove(hometown_clean, ",.*$"))))

sch <- schools |> mutate(key = norm(school), town = str_to_upper(city))

# Prefer a same-town match; fall back to a unique statewide name match
by_town <- md_players |> inner_join(sch, by = c("key", "town"), relationship = "many-to-many") |>
  distinct(name, team, .keep_all = TRUE)
unique_keys <- sch |> count(key) |> filter(n == 1) |> pull(key)
by_name <- md_players |> anti_join(by_town, by = c("name", "team")) |>
  filter(key %in% unique_keys) |>
  inner_join(sch |> select(-town), by = "key")

matched <- bind_rows(by_town, by_name)
message("Maryland players with a high school: ", nrow(md_players),
        "; matched to an NCES school: ", n_distinct(paste(matched$name, matched$team)))

matched |>
  group_by(nces_id, school, sector, street, city, zip, county, locale_label, lat, lon) |>
  summarise(players = n(), .groups = "drop") |>
  arrange(desc(players)) |>
  write_csv("data/md_schools_wbb.csv")

# Unmatched list, for review
md_players |> anti_join(matched, by = c("name", "team")) |>
  count(high_school_standardized, town, sort = TRUE) |>
  write_csv(file.path(raw_dir, "md_unmatched_high_schools.csv"))

# Prince George's County schools for the geocoding lab (lab_12)
# Every public and private school in the county with its street address.
# No coordinates: students geocode them. Level is derived from the name.
dir.create("labs/lab_12/data", showWarnings = FALSE, recursive = TRUE)
schools |>
  filter(county == "Prince George's County") |>
  mutate(level = case_when(
    str_detect(school, regex("elementary|primary|\\bES\\b", ignore_case = TRUE)) ~ "Elementary",
    str_detect(school, regex("middle", ignore_case = TRUE)) ~ "Middle",
    str_detect(school, regex("\\bhigh\\b|senior|secondary", ignore_case = TRUE)) ~ "High",
    str_detect(school, regex("academy|K-8|K8", ignore_case = TRUE)) ~ "Academy/K-8",
    TRUE ~ "Other")) |>
  left_join(matched |> count(nces_id, name = "wbb_players"), by = "nces_id") |>
  transmute(school, sector, level, street, city, state = "MD", zip, locale = locale_label,
            wbb_players = coalesce(wbb_players, 0L)) |>
  arrange(sector, school) |>
  write_csv("labs/lab_12/data/pg_schools.csv")
