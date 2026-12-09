# Season-by-season Division I women's basketball averages (per team per game),
# 2017-18 through 2025-26, from data/wbbstats18.csv ... wbbstats26.csv.
# Output: data/wbb_season_averages.csv (one row per season; `season` is text
# like "2017-18" so the ggplot chapter can use parse_number()).
library(tidyverse)
files <- sprintf("data/wbbstats%02d.csv", 18:26)
stats <- map_dfr(files, \(f) read_csv(f, show_col_types = FALSE, guess_max = 5000) |>
                   mutate(file = basename(f)))
out <- stats |>
  mutate(season = paste0("20", as.integer(str_extract(file, "\\d+")) - 1, "-", str_extract(file, "\\d+"))) |>
  group_by(season) |>
  summarise(teams = n(),
            games = sum(Games),
            points_per_game = sum(ForPoints) / games,
            three_point_attempts_per_game = sum(ThreePointAttempts) / games,
            three_point_pct = sum(ThreePointMade) / sum(ThreePointAttempts),
            turnovers_per_game = sum(Turnovers) / games,
            free_throw_attempts_per_game = sum(FreeThrowsAttempted) / games) |>
  mutate(across(where(is.double), \(x) round(x, 3)))
write_csv(out, "data/wbb_season_averages.csv")
print(out)
