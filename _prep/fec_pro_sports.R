# Match FEC individual contributions (pre-filtered by fec_bulk_filter.sh) to
# professional sports teams and leagues by the donor's EMPLOYER field.
#
# Outputs (data/):
#   pro_sports_contribs.csv  one row per contribution: cycle, contributor, city,
#                            state, zip, employer (as reported), occupation, date,
#                            amount, cmte_id, transaction type, sub_id
#   pro_teams.csv            lookup: employer string as reported -> team, league,
#                            womens, city, state (one team, many spellings)
#   fec_committees.csv       committees that received these contributions:
#                            cmte_id, name, type, designation, party, candidate
#
# Conduit rows (ActBlue, WinRed) and memo entries are dropped so earmarked
# gifts are counted once, at the recipient committee.
library(tidyverse)

raw <- "_prep/raw/fec"
cols <- c("cmte_id","amndt_ind","rpt_tp","transaction_pgi","image_num","transaction_tp",
          "entity_tp","name","city","state","zip_code","employer","occupation",
          "transaction_dt","transaction_amt","other_id","tran_id","file_num",
          "memo_cd","memo_text","sub_id")
conduits <- c("C00401224", "C00694323")  # ActBlue, WinRed

files <- list.files(raw, pattern = "^indiv\\d{2}_candidates\\.txt$", full.names = TRUE)
contribs <- map_dfr(files, function(f) {
  read_delim(f, delim = "|", col_names = cols, col_types = cols(.default = "c"),
             quote = "", na = "", progress = FALSE) |>
    mutate(cycle = 2000L + as.integer(str_extract(basename(f), "\\d{2}")))
}) |>
  filter(entity_tp == "IND", is.na(memo_cd), !cmte_id %in% conduits) |>
  mutate(emp = employer |> str_to_upper() |> str_replace_all("[.']", "") |>
           str_replace_all("[^A-Z0-9& ]", " ") |> str_squish())

teams <- read_csv("_prep/pro_teams_base.csv", show_col_types = FALSE)
norm <- function(x) x |> str_to_upper() |> str_replace_all("[.']", "") |>
  str_replace_all("[^A-Z0-9& ]", " ") |> str_squish()

# Patterns per team, from most to least specific
distinctive <- readLines("_prep/fec_patterns.R") |> paste(collapse = " ") |>
  str_extract("distinctive <- c\\((.*?)\\)", group = 1) |>
  str_extract_all('"([^"]+)"') |> unlist() |> str_remove_all('"') |> norm()
league_rows <- teams |> filter(str_detect(team, "League|Association"))
team_rows <- teams |> anti_join(league_rows, by = "team")

nick_prefix <- "((THE|LA|LOS ANGELES|NY|NEW YORK|SD|SF|AZ|OKC|KC|PHILA|PHILLY|NJ|DC|TB|STL|ST LOUIS|NFL|NBA|MLB|NHL|WNBA|MLS|NWSL) )*"
nick_suffix <- "( (INC|LLC|LP|CORP|ORGANIZATION|ORG|FOUNDATION|CHARITIES|HOLDINGS|GROUP|BASEBALL CLUB|CLUB|NFL|NBA|MLB|NHL|WNBA|MLS|NWSL))*"

pat <- bind_rows(
  team_rows |> transmute(team, p = norm(team), kind = "full name"),
  team_rows |> filter(!is.na(alt_names)) |>
    separate_longer_delim(alt_names, ";") |> transmute(team, p = norm(alt_names), kind = "former/alt name"),
  team_rows |> filter(norm(nickname) %in% distinctive | str_detect(nickname, " ")) |>
    transmute(team, p = norm(nickname), kind = "nickname"),
  team_rows |> crossing(sport = c("FOOTBALL","BASEBALL","BASKETBALL","HOCKEY","SOCCER")) |>
    transmute(team, p = paste(norm(nickname), sport), kind = "nickname + sport")
) |>
  filter(p != "ATHLETICS") |>   # bare "ATHLETICS" is usually a college department
  distinct(team, p, .keep_all = TRUE) |>
  # a pattern claimed by two teams (e.g. "GIANTS BASEBALL" is fine, "GIANTS" is not used)
  group_by(p) |> filter(n_distinct(team) == 1) |> ungroup() |>
  # A bare nickname must be (nearly) the whole employer string: "LA LAKERS",
  # "KRAKEN", "ORIOLES INC" yes; "CASTLE CO-PACKERS", "PAWTUCKET RED SOX" no.
  mutate(rx = if_else(kind == "nickname",
                      paste0("^", nick_prefix, p, nick_suffix, "$"),
                      paste0("\\b", p, "\\b")),
         len = nchar(p))

league_rx <- c(
  "National Football League" = "^(THE )?(NFL|NATIONAL FOOTBALL LEAGUE)( (INC|LLC|ENTERPRISES|FILMS|NETWORK|PROPERTIES|PLAYERS ASSOCIATION|MEDIA))*$|^NATIONAL FOOTBALL LEAGUE\\b",
  "National Basketball Association" = "^(THE )?(NBA|NATIONAL BASKETBALL ASSOCIATION)( (INC|LLC|PROPERTIES|ENTERTAINMENT|MEDIA VENTURES))*$|^NATIONAL BASKETBALL ASSOCIATION\\b",
  "Women's National Basketball Association" = "^(THE )?(WNBA|WOMENS NATIONAL BASKETBALL ASSOCIATION)( (INC|LLC|ENTERPRISES))*$",
  "Major League Baseball" = "^(THE )?(MLB|MAJOR LEAGUE BASEBALL)( (INC|LLC|ADVANCED MEDIA|NETWORK|PROPERTIES|PLAYERS ASSOCIATION|COMMISSIONERS OFFICE|OFFICE OF THE COMMISSIONER))*$|^MAJOR LEAGUE BASEBALL\\b",
  "National Hockey League" = "^(THE )?(NHL|NATIONAL HOCKEY LEAGUE)( (INC|LLC|ENTERPRISES|NETWORK))*$|^NATIONAL HOCKEY LEAGUE\\b",
  "Major League Soccer" = "^MAJOR LEAGUE SOCCER\\b",   # bare "MLS" is usually real estate
  "National Women's Soccer League" = "^(THE )?(NWSL|NATIONAL WOMENS SOCCER LEAGUE)\\b")

employers <- contribs |> distinct(emp) |> filter(!is.na(emp))

team_hits <- pat |>
  pmap_dfr(function(team, p, kind, rx, len) {
    e <- employers$emp[str_detect(employers$emp, rx)]
    if (length(e)) tibble(emp = e, team = team, kind = kind, len = len) else NULL
  })
league_hits <- imap_dfr(league_rx, function(rx, team) {
  e <- employers$emp[str_detect(employers$emp, rx)]
  if (length(e)) tibble(emp = e, team = team, kind = "league", len = 100) else NULL
})

# One team per employer string: league rules first, then the longest team pattern
lookup <- bind_rows(league_hits, team_hits) |>
  arrange(emp, desc(len)) |>
  distinct(emp, .keep_all = TRUE)

# Known false-positive employers (not a team, despite the name)
not_teams <- regex(paste(c(
  "DEPARTMENT OF PUBLIC SAFETY", "\\bDPS\\b", "TEXAS RANGERS? (DIVISION|COMPANY|LAW)",
  "BREWERS ASSOCIATION", "\\bBAR\\b", "GRILL", "RESTAURANT", "TAVERN", "PUB\\b",
  "LITTLE LEAGUE", "YOUTH", "HIGH SCHOOL", "UNIVERSITY", "COLLEGE",
  "CREDIT UNION", "INSURANCE AGENCY", "DENTAL", "CHURCH", "BOOSTER", "FAN CLUB",
  "ALUMNI", "RETIRED", "SELF EMPLOYED",
  "FIRE (DEPT|DEPARTMENT|FIGHTERS|PROTECTION)", "\\bNBC\\b", "PHOTOGRAPHY",
  "ANGEL CITY (ENT|AIR|MASSAGE|TALENT|CHORALE)", "LEGACY (PLANNING|LAW)",
  "WEST MICHIGAN", "PACIFIC PRO FOOTBALL", "FIRE (& ?|AND )?RESCUE", "WATSON LAW",
  "UNITED STATES", "IMMIGRATION", "RAVENS GROUP", "COLUMBUS LIONS", "OKC DODGERS", "^CHICAGO FIRE$"), collapse = "|"))
lookup <- lookup |> filter(!str_detect(emp, not_teams))

matched <- contribs |>
  inner_join(lookup |> select(emp, team, match_kind = kind), by = "emp") |>
  left_join(teams |> select(team, league, womens, team_city = city, team_state = state), by = "team")

out <- matched |>
  transmute(cycle, contributor_name = name, contributor_city = city,
            contributor_state = state, contributor_zip = str_sub(zip_code, 1, 5),
            employer, occupation,
            contribution_date = mdy(transaction_dt),
            amount = as.numeric(transaction_amt),
            cmte_id, transaction_tp, sub_id) |>
  arrange(cycle, contribution_date)
write_csv(out, "data/pro_sports_contribs.csv")

# Lookup students join on: employer as reported -> team
matched |>
  distinct(employer, team, league, womens, team_city, team_state) |>
  arrange(league, team, employer) |>
  write_csv("data/pro_teams.csv")

# Committee master (with candidate name), only committees in the data
cm <- map_dfr(list.files(raw, "^cm\\d{2}\\.txt$", full.names = TRUE), function(f)
  read_delim(f, "|", col_names = FALSE, col_types = cols(.default = "c"), quote = "") |>
    transmute(cmte_id = X1, cmte_name = X2, cmte_type = X10, cmte_designation = X9,
              cmte_party = X11, cand_id = X15,
              cycle = 2000L + as.integer(str_extract(basename(f), "\\d{2}"))))
cn <- map_dfr(list.files(raw, "^cn\\d{2}\\.txt$", full.names = TRUE), function(f)
  read_delim(f, "|", col_names = FALSE, col_types = cols(.default = "c"), quote = "") |>
    transmute(cand_id = X1, cand_name = X2, cand_party = X3, cand_office = X6,
              cand_state = X5))
committees <- cm |>
  semi_join(out, by = "cmte_id") |>
  arrange(cmte_id, desc(cycle)) |>
  distinct(cmte_id, .keep_all = TRUE) |>
  left_join(cn |> distinct(cand_id, .keep_all = TRUE), by = "cand_id") |>
  select(-cycle)
write_csv(committees, "data/fec_committees.csv")

message("Contributions: ", nrow(out), "; employer strings: ", n_distinct(matched$employer),
        "; teams: ", n_distinct(matched$team), "; committees: ", nrow(committees))
print(count(matched, league, cycle) |> pivot_wider(names_from = cycle, values_from = n))
