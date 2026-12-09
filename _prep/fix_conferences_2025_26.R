# The conference column in the 2025-26 roster files came from a stale team list
# (pre-2023 alignment: Texas in the Big 12, BYU in the WCC, UCLA in the Pac-12...).
# This builds a roster team -> 2025-26 conference crosswalk from the 2025-26 game
# logs and writes _prep/conference_fixes_2025_26.csv (team, old, new) for
# _prep/fix_conferences_2025_26.py to apply to the roster CSVs.
suppressMessages(library(tidyverse))
logs <- read_csv("~/code/dwillis.github.io/docs/sports-data-files/wbblogs26.csv", show_col_types = FALSE) |>
  distinct(Team, Conference) |>
  mutate(new = str_remove(Conference, " WBB$") |>
           recode("A-10" = "Atlantic 10", "A-Sun" = "ASUN", "AEC" = "America East", "American" = "AAC",
                  "CUSA" = "C-USA", "Ivy" = "Ivy League", "MWC" = "Mountain West",
                  "Southern" = "SoCon", "Summit" = "Summit League"))
# "old" comes from the upstream team list, which is where the stale values originated,
# so rerunning this after the roster files are fixed still reproduces the fix list.
rosters <- read_csv("~/code/womens-college-basketball/teams.csv", show_col_types = FALSE) |>
  filter(division == "I") |> distinct(team, old = conference) |>
  semi_join(read_csv("data/wbb_rosters_2025_26.csv", show_col_types = FALSE), join_by(team))
norm <- function(x) x |> str_replace("St\\.?$", "State") |> str_replace(" St\\. ", " State ") |>
  str_to_lower() |> str_remove_all("[^a-z]")
manual <- tribble(~team, ~Team,
  "Albany", "Albany (NY)", "Arkansas-Little Rock", "Little Rock", "Boston", "Boston University",
  "CSUN", "Cal State Northridge", "Central Connecticut", "Central Connecticut State",
  "Central Florida", "UCF", "UConn", "Connecticut", "Tex. A&M-Commerce", "East Texas A&M",
  "Fairleigh Dickinson", "FDU", "FIU", "Florida International", "Long Island", "Long Island University",
  "LSU", "Louisiana State", "UMass Lowell", "Massachusetts-Lowell", "Loyola-Maryland", "Loyola (MD)",
  "Loyola-Chicago", "Loyola (IL)", "UMBC", "Maryland-Baltimore County", "Miami Ohio", "Miami (OH)",
  "Miami", "Miami (FL)", "UNCW", "UNC Wilmington", "UNLV", "Nevada-Las Vegas",
  "New Jersey Institute of Technology", "NJIT", "N.C. A&T", "North Carolina A&T",
  "UT-Rio Grande Valley", "Texas-Rio Grande Valley", "Prairie View A&M", "Prairie View",
  "St. John's", "St. John's (NY)", "Saint Joseph's (PA)", "Saint Joseph's", "St. Thomas (MN)", "St. Thomas",
  "Sam Houston State", "Sam Houston", "Southern Cal", "Southern California",
  "Southern Ill.", "Southern Illinois", "SIUE", "SIU Edwardsville", "Southern Ind.", "Southern Indiana",
  "Southern Miss", "Southern Mississippi", "UT Martin", "Tennessee-Martin", "Texas Christian", "TCU",
  "Texas-Arlington", "UT Arlington", "Texas-El Paso", "UTEP", "UT-San Antonio", "UTSA",
  "Western Ky.", "Western Kentucky", "Presbyterian College", "Presbyterian", "IUPUI", "IU Indy",
  "USC Upstate", "South Carolina Upstate", "A&M-Corpus Christi", "Texas A&M-Corpus Christi",
  "Lindenwood (MO)", "Lindenwood")
auto <- rosters |> anti_join(manual, join_by(team)) |> mutate(k = norm(team)) |>
  inner_join(logs |> mutate(k = norm(Team)) |> select(k, Team), join_by(k)) |> select(team, Team)
xwalk <- bind_rows(auto, manual) |> left_join(logs |> select(Team, new), join_by(Team))
fixes <- rosters |> inner_join(xwalk, join_by(team)) |> filter(old != new) |> select(team, old, new)
cat("Roster teams without a 2025-26 log match (left unchanged):",
    paste(setdiff(rosters$team, xwalk$team), collapse = ", "), "\n")
print(fixes, n = 100)
write_csv(fixes, "_prep/conference_fixes_2025_26.csv")
# roster team name -> Sports Reference name (wbbstats/wbblogs), with 2025-26 conference
write_csv(xwalk |> rename(stats_name = Team, conference = new), "_prep/wbb_team_name_xwalk_2025_26.csv")
