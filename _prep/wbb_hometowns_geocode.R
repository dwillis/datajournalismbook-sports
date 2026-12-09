# Geocode U.S. hometowns of 2025-26 women's college basketball players.
#
# 1. Split hometown_clean into city + state (using the already-clean state_clean).
# 2. Match to the Census Gazetteer (places, then county subdivisions such as
#    "Brooklyn borough") on normalized name + state.
# 3. Geocode whatever is left with tidygeocoder (ArcGIS), cached on disk.
# 4. Assign every point to a county with a spatial join to TIGER counties.
#
# Output: data/wbb_hometowns_geocoded.csv
#   hometown_clean, city, state, lat, lon, county_fips, county_name, match_method
library(tidyverse)
library(sf)
library(tigris)
library(tidygeocoder)
options(tigris_use_cache = TRUE)

raw_dir <- "_prep/raw/gazetteer"
dir.create(raw_dir, showWarnings = FALSE, recursive = TRUE)

gaz <- function(kind) {
  zip <- file.path(raw_dir, sprintf("2024_Gaz_%s_national.zip", kind))
  if (!file.exists(zip)) {
    download.file(sprintf("https://www2.census.gov/geo/docs/maps-data/data/gazetteer/2024_Gazetteer/2024_Gaz_%s_national.zip", kind),
                  zip, mode = "wb")
  }
  read_tsv(zip, show_col_types = FALSE) |>
    rename_with(str_trim) |>
    transmute(state = USPS, gaz_name = NAME, lat = INTPTLAT, lon = INTPTLONG,
              pop_rank = ALAND)  # larger land area wins ties
}

# "Fort Washington CDP" -> "FORT WASHINGTON"; "St. Louis" -> "SAINT LOUIS"
norm <- function(x) {
  x |>
    str_to_upper() |>
    str_remove("\\s+(CITY AND BOROUGH|CITY|TOWN|TOWNSHIP|VILLAGE|BOROUGH|CDP|MUNICIPALITY|PLANTATION|CHARTER TOWNSHIP|UNIFIED GOVERNMENT|METROPOLITAN GOVERNMENT.*|CONSOLIDATED GOVERNMENT.*|\\(BALANCE\\))$") |>
    str_remove("\\s+(CITY|TOWN|BOROUGH)$") |>
    str_replace_all("^(ST|ST\\.)\\s", "SAINT ") |>
    str_replace_all("^(FT|FT\\.)\\s", "FORT ") |>
    str_replace_all("^(MT|MT\\.)\\s", "MOUNT ") |>
    str_replace_all("[^A-Z ]", "") |>
    str_squish()
}

places <- bind_rows(gaz("place") |> mutate(src = "gazetteer_place", pri = 1),
                    gaz("cousubs") |> mutate(src = "gazetteer_cousub", pri = 2)) |>
  mutate(key = norm(gaz_name)) |>
  arrange(state, key, pri, desc(pop_rank)) |>
  distinct(state, key, .keep_all = TRUE)

rosters <- read_csv("data/wbb_rosters_2025_26.csv", guess_max = 20000, show_col_types = FALSE)

towns <- rosters |>
  filter(country_clean == "USA", !is.na(hometown_clean), !is.na(state_clean)) |>
  distinct(hometown_clean, state = state_clean) |>
  mutate(city = str_trim(str_remove(hometown_clean, ",.*$")),
         # "BURLINGTON NJ" (no comma): drop a trailing state token
         city = if_else(!str_detect(hometown_clean, ","),
                        str_trim(str_remove(city, "\\s+[A-Z\\.]{2,6}$")), city),
         key = norm(city))

matched <- towns |>
  left_join(places |> select(state, key, lat, lon, src), by = c("state", "key"))

todo <- matched |> filter(is.na(lat)) |> select(hometown_clean, state, city)
message("Gazetteer matched ", sum(!is.na(matched$lat)), " of ", nrow(matched),
        "; geocoding ", nrow(todo))

cache <- "_prep/raw/hometown_geocode_cache.csv"
done <- if (file.exists(cache)) read_csv(cache, show_col_types = FALSE) else
  tibble(hometown_clean = character(), state = character(), lat = double(), lon = double())
need <- todo |> anti_join(done, by = c("hometown_clean", "state"))
if (nrow(need) > 0) {
  coded <- need |>
    mutate(q = paste0(city, ", ", state, ", USA")) |>
    geocode(address = q, method = "arcgis", lat = lat, long = lon) |>
    select(hometown_clean, state, lat, lon)
  done <- bind_rows(done, coded)
  write_csv(done, cache)
}

out <- matched |>
  rows_update(done |> filter(!is.na(lat)) |>
                semi_join(todo, by = c("hometown_clean", "state")) |>
                mutate(src = "arcgis"),
              by = c("hometown_clean", "state"), unmatched = "ignore")

# County assignment by point-in-polygon
counties <- counties(cb = TRUE, year = 2023) |> st_transform(4326) |>
  select(county_fips = GEOID, county_name = NAMELSAD, county_state = STUSPS)
pts <- out |> filter(!is.na(lat)) |> st_as_sf(coords = c("lon", "lat"), crs = 4326, remove = FALSE)
with_county <- st_join(pts, counties, join = st_within) |> st_drop_geometry()

final <- out |>
  left_join(with_county |> select(hometown_clean, state, county_fips, county_name, county_state),
            by = c("hometown_clean", "state")) |>
  # a geocode that lands outside the stated state is suspect
  mutate(flag_state_mismatch = !is.na(county_state) & county_state != state) |>
  select(hometown_clean, city, state, lat, lon, county_fips, county_name,
         match_method = src, flag_state_mismatch)

write_csv(final, "data/wbb_hometowns_geocoded.csv")
message("Rows: ", nrow(final), "; with county: ", sum(!is.na(final$county_fips)),
        "; state mismatches: ", sum(final$flag_state_mismatch, na.rm = TRUE))
print(count(final, match_method))
