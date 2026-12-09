# Parse the Maryland Lottery and Gaming monthly sports wagering workbooks
# (downloaded by md_wagering_download.R) into tidy CSVs for the book.
#
# Outputs (in data/):
#   md_wagering_YYYY_MM.csv     one file per month, one row per licensee per channel
#   md_wagering_by_sport.csv    month x sport (statewide), June 2023 onward
#   md_wagering_licensees.csv   distinct licensee names as reported, a starting
#                               point for the hand-built lookup
#   md_wagering_checks.csv      parsed licensee sums vs. the workbook's own totals
library(tidyverse)
library(readxl)
library(janitor)

raw_dir <- "_prep/raw/md_wagering"
files <- list.files(raw_dir, pattern = "^md_wagering_\\d{4}_\\d{2}\\.xlsx$", full.names = TRUE)

std_cols <- c("handle", "prizes_paid", "hold_pct", "promo_play",
              "other_deductions", "taxable_win", "contribution", "expired_prizes")

parse_licensees <- function(path) {
  month <- ym(str_extract(basename(path), "\\d{4}_\\d{2}"))
  sheets <- excel_sheets(path)
  # Some months add an "Instructions" sheet; the data sheet is the first one
  # that is neither instructions nor bets by sport.
  data_sheet <- sheets[!str_detect(sheets, regex("bets by sport|instruction", ignore_case = TRUE))][1]
  d <- read_excel(path, sheet = data_sheet, col_names = FALSE, .name_repair = "minimal",
                  col_types = "text")
  d <- d[, 1:10]
  names(d) <- c("licensee", "period", std_cols)
  a <- d$licensee
  hdr <- which(a == "Licensee")
  map_dfr(hdr, function(h) {
    # channel label sits a couple of rows above the header
    above <- a[max(1, h - 4):(h - 1)]
    channel <- case_when(
      any(str_detect(above, "^RETAIL"), na.rm = TRUE) ~ "retail",
      any(str_detect(above, "^MOBILE"), na.rm = TRUE) ~ "mobile",
      TRUE ~ "combined")
    # block runs through its Combined/Total row (the FYTD row just below it
    # is dropped later). Not every month has the "(Totals may not..." note.
    rest <- a[(h + 2):length(a)]
    end <- h + 1 + which(str_detect(rest, regex("^(combined|total|mobile and retail)",
                                                 ignore_case = TRUE)))[1]
    block <- d[(h + 2):end, ]
    block |>
      filter(!(is.na(licensee) & is.na(period))) |>
      mutate(row_type = if_else(!is.na(licensee), "month", "fytd")) |>
      filter(row_type == "month") |>
      mutate(channel = channel, month = month, .before = 1)
  }) |>
    mutate(across(all_of(std_cols), ~ suppressWarnings(as.numeric(.x)))) |>
    select(month, channel, licensee, all_of(std_cols))
}

all <- map_dfr(files, parse_licensees)

is_total <- function(x) str_detect(x, regex("^(combined|total|mobile and retail)", ignore_case = TRUE))

licensee_rows <- all |> filter(channel != "combined", !is_total(licensee)) |>
  mutate(licensee = str_squish(licensee))
total_rows <- all |> filter(is_total(licensee))

# Check: licensee sums match the workbook's channel totals
checks <- licensee_rows |>
  group_by(month, channel) |>
  summarise(parsed_handle = sum(handle, na.rm = TRUE), .groups = "drop") |>
  left_join(total_rows |> filter(channel != "combined") |>
              select(month, channel, reported_handle = handle),
            by = c("month", "channel")) |>
  mutate(diff = round(parsed_handle - reported_handle, 2))
write_csv(checks, "data/md_wagering_checks.csv")
bad <- checks |> filter(is.na(diff) | abs(diff) > 1)
if (nrow(bad) > 0) { message("Handle totals that do not match:"); print(bad, n = Inf) }

# One CSV per month, same columns in each (the stacking lesson)
licensee_rows |>
  mutate(month = format(month, "%Y-%m-%d")) |>
  group_split(month) |>
  walk(function(m) write_csv(m, sprintf("data/md_wagering_%s.csv",
                                        format(ymd(m$month[1]), "%Y_%m"))))

# Distinct reported names: the raw material for md_wagering_licensees.csv
licensee_rows |>
  group_by(channel, licensee) |>
  summarise(first_month = min(month), last_month = max(month),
            months_reported = n(), .groups = "drop") |>
  arrange(channel, licensee) |>
  write_csv("data/md_wagering_licensee_names.csv")

# Bets by sport, monthly statewide block only (the first table on the sheet)
parse_sport <- function(path) {
  sheets <- excel_sheets(path)
  # Usually "Bets By Sport", but July 2025 calls it "Dashboard"
  s <- sheets[str_detect(sheets, regex("bets by sport|dashboard", ignore_case = TRUE))]
  if (length(s) == 0) return(NULL)
  month <- ym(str_extract(basename(path), "\\d{4}_\\d{2}"))
  d <- read_excel(path, sheet = s[1], col_names = FALSE, .name_repair = "minimal",
                  col_types = "text")
  hdr_row <- which(apply(d, 1, function(r) any(r == "Total Wagered", na.rm = TRUE)))[1]
  # e.g. November 2024: "Bets by sport data is not available at this time..."
  if (is.na(hdr_row)) { message("No bets-by-sport table: ", basename(path)); return(NULL) }
  hdr <- as.character(unlist(d[hdr_row, ]))
  total_row <- which(d[[1]] == "Total")[1]
  block <- d[(hdr_row + 1):total_row, ]
  names(block) <- c("sport", hdr[-1])
  block |>
    clean_names() |>
    select(sport, total_wagered, total_payouts, hold) |>
    filter(!is.na(sport)) |>
    mutate(across(-sport, as.numeric), month = month, .before = 1)
}
by_sport <- map_dfr(files, parse_sport)
write_csv(by_sport, "data/md_wagering_by_sport.csv")

message("Months parsed: ", n_distinct(licensee_rows$month),
        "; licensee rows: ", nrow(licensee_rows),
        "; sport rows: ", nrow(by_sport))
