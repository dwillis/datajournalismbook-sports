# Data Journalism with R and the Tidyverse: Sports Edition

This is the course book for **JOUR 472/772** at the Philip Merrill College of Journalism, University of Maryland. It teaches data journalism in R and the tidyverse, and it uses sports data throughout. Women's sports come first wherever possible.

Students work with real, messy data that reporters actually use:

- **Women's college basketball**: rosters for every NCAA division from 2020-21 to 2026-27, game logs, season stats, coaching histories and player hometowns
- **Maryland sports wagering**: monthly handle and hold by sportsbook from the state's gaming regulator
- **Money and power**: Maryland Stadium Authority payments, campaign spending on sports, and political donations from pro sports employees (FEC)
- **Maryland high school sports**: MPSSAA championship record books (in PDF) and the high schools college players come from
- **Text**: coaches' and players' press conference transcripts, and Maryland Athletics news releases

## What the book covers

It starts with how to find and think about data stories, along with ethics, public records and R basics. From there it moves on to:

- aggregating, filtering, mutating and working with dates
- cleaning data with janitor and OpenRefine, and pulling data out of PDFs
- joining data and pulling Census data with tidycensus
- visualizing data with ggplot2 and Datawrapper, and mapping with sf
- scraping with rvest
- text analysis with tidytext
- basic statistics
- using LLMs for extraction, and writing with and about data

The chapter order is set in [`_quarto.yml`](_quarto.yml).

## Repository layout

| Path | What's there |
|---|---|
| `*.qmd` | Book chapters. Only the files listed under `chapters:` in `_quarto.yml` are rendered. `geographic-basics.qmd` is an unrendered draft for the GIS unit. |
| `pre_labs/pre_lab_NN/` | Guided walkthroughs students do before class: an `.Rmd`, its data and images, and `pre_lab_NN.zip` for students to download |
| `labs/lab_NN/` | Graded assignments, set up the same way as the pre-labs |
| `data/` | Data files the chapters read. [`data/sports_data.md`](data/sports_data.md) documents each file: where it came from, how it was built, known problems, and which chapters use it |
| `images/`, `pdfs/` | Screenshots and source PDFs used in chapters |
| `_prep/` | Instructor-only material: scripts that download and build the data, raw downloads (`raw/`), a check file for PDF extractions (`answer_keys/`; lab answer keys are kept in a separate private repo), and Religion Edition files that were retired but kept (`retired/`) |
| `_book/` | Rendered HTML output |

## Working on the book

You need [R](https://www.r-project.org/), [RStudio](https://posit.co/download/rstudio-desktop/) and [Quarto](https://quarto.org/). Most chapters need only `tidyverse` and `janitor`. Some units also use `lubridate`, `sf`, `tigris`, `tidycensus`, `tidygeocoder`, `rvest`, `refinr`, `tidytext`, `ggthemes`, `ggrepel`, `corrr`, `ellmer` and `mall`.

Render the book from the repository root:

```bash
quarto render
```

The output goes to `_book/`.

### Student download bundles

Each pre-lab and lab folder has a `<folder>.zip` that students download. These zips are generated files, so don't edit them by hand. Rebuild them after you change anything in a folder:

```bash
_prep/build_bundles.sh
```

To rebuild only certain folders, pass them as arguments:

```bash
_prep/build_bundles.sh labs/lab_06 pre_labs/pre_lab_06
```

The script zips each folder's contents at the root of the zip. It leaves out macOS junk files, old zips and instructor-only files (`student.*`, `*answer*`, `*_key.*`).

### Updating data

Most derived files in `data/` have a script in `_prep/` that rebuilds them, and `data/sports_data.md` says which script makes which file. Two don't: `md_sports_payments.csv` and `md_sports_expenditures.csv` are filtered subsets of larger state files, and `data/sports_data.md` describes how the rows were chosen. When you change a data file, update that document. If a pre-lab or lab uses its own copy of the file, copy it into that folder and rebuild its bundle. The "Still to collect" section of `data/sports_data.md` lists known gaps, such as a clean 2025-26 game log and the missing January 2024 wagering report.

## Credits and license

Matt Waite wrote the original material for his data journalism class at the University of Nebraska-Lincoln. Derek Willis and Sean Mussenden adapted it for the University of Maryland, with contributions from Sarah Cohen of Arizona State University. The roster data comes from the [Sports Roster Data](https://github.com/Sports-Roster-Data/womens-college-basketball) project at the University of Maryland.

The text is licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) (Attribution-NonCommercial-ShareAlike). You can share and adapt it for noncommercial purposes, as long as you give credit and release your changes under the same license. See [`LICENSE`](LICENSE).
