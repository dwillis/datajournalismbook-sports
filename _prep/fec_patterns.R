# Build the fixed-string word patterns used to pre-filter FEC bulk files.
# Broad on purpose: false positives are removed when matching in fec_pro_sports.R.
library(tidyverse)
teams <- read_csv("_prep/pro_teams_base.csv", show_col_types = FALSE)

# Nicknames that are safe to search for on their own (not everyday words)
distinctive <- c("Ravens","Steelers","Packers","Bengals","Seahawks","Buccaneers","49ers",
  "Commanders","Redskins","Celtics","Knicks","Cavaliers","Timberwolves","Raptors","Grizzlies",
  "Pelicans","76ers","Lakers","Clippers","Mavericks","Nuggets","Pistons","Mystics","Valkyries",
  "Orioles","Yankees","Mets","Dodgers","Phillies","Red Sox","White Sox","Astros","Blue Jays",
  "Diamondbacks","Padres","Blackhawks","Bruins","Penguins","Canadiens","Canucks","Oilers",
  "Golden Knights","Maple Leafs","Red Wings","Blue Jackets","Kraken","Islanders","Sounders",
  "Whitecaps","Timbers","Gotham FC","Angel City","Bay FC","Red Bulls","LAFC","NYCFC")

norm <- function(x) x |> str_to_upper() |> str_replace_all("[.']", "") |> str_squish()

pats <- c(teams$team, unlist(str_split(na.omit(teams$alt_names), ";")),
          teams$nickname[str_detect(teams$nickname, " ")],  # multiword nicknames
          distinctive,
          paste(teams$nickname, c("FOOTBALL","BASEBALL","BASKETBALL","HOCKEY","SOCCER")),
          "NFL","NBA","WNBA","MLB","NHL","MLS","NWSL",
          "NATIONAL FOOTBALL LEAGUE","NATIONAL BASKETBALL ASSOCIATION",
          "MAJOR LEAGUE BASEBALL","NATIONAL HOCKEY LEAGUE","MAJOR LEAGUE SOCCER",
          "NATIONAL WOMENS SOCCER LEAGUE","WOMENS NATIONAL BASKETBALL ASSOCIATION") |>
  norm() |> unique()
# Also keep dotted spellings ("ST. LOUIS", "D.C. UNITED") since grep -F is literal
pats <- unique(c(pats, str_to_upper(c(teams$team, unlist(str_split(na.omit(teams$alt_names), ";"))))))
writeLines(pats, "_prep/fec_patterns.txt")
message(length(pats), " patterns")
