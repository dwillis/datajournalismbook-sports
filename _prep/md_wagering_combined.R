# Stack the monthly wagering CSVs into one file for lab_08, with spreadsheet-style
# column headers (students run clean_names()) and the month as text like
# "November 2022" (students parse it with lubridate::my()).
suppressMessages(library(tidyverse))
files <- list.files("data", pattern = "^md_wagering_\\d{4}_\\d{2}\\.csv$", full.names = TRUE)
read_csv(files, show_col_types = FALSE) |>
  arrange(month, channel, licensee) |>
  transmute(
    Month = format(month, "%B %Y"),
    Channel = str_to_title(channel),
    Licensee = licensee,
    Handle = round(handle, 2),
    `Prizes Paid` = round(prizes_paid, 2),
    `Hold %` = round(hold_pct, 4),
    `Promotion Play` = round(promo_play, 2),
    `Other Deductions` = round(other_deductions, 2),
    `Taxable Win` = round(taxable_win, 2),
    `Contributions to the State` = round(contribution, 2),
    `Expired Prizes` = round(expired_prizes, 2)
  ) |>
  write_csv("data/md_wagering_2022_2026.csv")
