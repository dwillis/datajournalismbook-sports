# Download Maryland Lottery and Gaming monthly sports wagering workbooks.
# The index pages are behind Cloudflare, so we try the upload-path pattern:
#   wp-content/uploads/YYYY/MM/<Month>-<YYYY>-Sports-Wagering-Data.xlsx
# where YYYY/MM is usually the month after the report month.
library(httr)
library(lubridate)

out_dir <- "_prep/raw/md_wagering"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

months <- seq(ymd("2022-11-01"), floor_date(today(), "month") - months(1), by = "month")
found <- data.frame(report_month = character(), url = character())

for (i in seq_along(months)) {
  m <- months[i]
  dest <- file.path(out_dir, format(m, "md_wagering_%Y_%m.xlsx"))
  if (file.exists(dest)) next
  names_to_try <- c(format(m, "%B-%Y-Sports-Wagering-Data.xlsx"),
                    format(m, "%B-%Y-Sports-Wagering-Data-1.xlsx"))
  uploads <- m + months(c(1, 0, 2))
  got <- FALSE
  for (u in uploads) {
    for (n in names_to_try) {
      url <- paste0("https://www.mdgaming.com/wp-content/uploads/",
                    format(as_date(u), "%Y/%m/"), n)
      r <- GET(url, user_agent("Mozilla/5.0"), timeout(30))
      Sys.sleep(1)
      if (status_code(r) == 200 && grepl("spreadsheet", headers(r)$`content-type`)) {
        writeBin(content(r, "raw"), dest)
        found <- rbind(found, data.frame(report_month = format(m, "%Y-%m"), url = url))
        got <- TRUE
        break
      }
    }
    if (got) break
  }
  message(format(m, "%Y-%m"), if (got) " ok" else " NOT FOUND")
}
write.csv(found, file.path(out_dir, "urls_found.csv"), row.names = FALSE)
