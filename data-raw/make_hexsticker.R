# Generate hex sticker for any NGE package or STAC catalogue
# Package: `Rscript data-raw/make_hexsticker.R` reads the name from DESCRIPTION, no edits per repo.
# STAC catalogue repo: the same command draws `stac` / the icon / `<type> bc` when the origin
# remote is named stac_<type>_bc (in DESCRIPTION, stac.<type>.bc); `Rscript
# data-raw/make_hexsticker.R <type>`, e.g. `... floodplains`, names the type outright.

if (!requireNamespace("pak", quietly = TRUE)) {
  install.packages("pak")
}

if (!requireNamespace("hexSticker", quietly = TRUE)) {
  pak::pkg_install("hexSticker")
}

library(hexSticker)

# One line of git output, or NA where git is missing (system2() then errors), fails (it then
# only warns, and sets the status attribute) or prints nothing.
git_line <- function(...) {
  if (!nzchar(Sys.which("git"))) return(NA_character_)
  out <- suppressWarnings(system2("git", c(...), stdout = TRUE, stderr = FALSE))
  if (!is.null(attr(out, "status")) || length(out) != 1 || !nzchar(out)) NA_character_ else out
}

# Every path below is relative to the repo root, and git answers from any subdirectory, so
# refuse a run from inside a repo but not at its root: from data-raw/, this would write a
# second man/figures/ there. A DESCRIPTION here marks a package's own root, nested or not.
toplevel <- git_line("rev-parse", "--show-toplevel")
at_root <- !is.na(toplevel) && normalizePath(toplevel) == normalizePath(getwd())
if (!is.na(toplevel) && !at_root && !file.exists("DESCRIPTION")) {
  stop("Run from the repo root (", toplevel, "), not ", getwd())
}

# The type given on the command line wins, and then nothing is read to find it; an empty one
# counts as none.
catalogue_type <- commandArgs(trailingOnly = TRUE)[1]
if (!is.na(catalogue_type) && !nzchar(catalogue_type)) catalogue_type <- NA_character_
if (is.na(catalogue_type)) {
  # The origin remote's repo name, not the directory's: a worktree's directory is named for the
  # worktree. Only at the root, so a package nested in another repo is not named for that repo.
  remote <- if (at_root) git_line("remote", "get-url", "origin") else NA_character_
  remote_name <- if (is.na(remote)) {
    NA_character_
  } else {
    sub("\\.git$", "", sub(".*[/:]", "", sub("/+$", "", remote)))
  }
  desc_name <- if (file.exists("DESCRIPTION")) {
    read.dcf("DESCRIPTION", fields = "Package")[[1]]
  } else {
    NA_character_
  }

  # A catalogue goes by its repo name: its DESCRIPTION, where it has one, is an renv manifest
  # whose name can lag a rename. A package goes by DESCRIPTION, as it always has.
  catalogue_name <- function(x) !is.na(x) && grepl("^stac[._].+[._]bc$", x)
  # Why no catalogue name came from the remote, for the two stops below: each cause has its own
  # remedy, so each state git can be in is told apart rather than read off one NA.
  no_remote <- if (!nzchar(Sys.which("git"))) {
    "git is not on the PATH"
  } else if (is.na(git_line("--version"))) {
    "git is on the PATH but does not run (on a Mac: xcode-select --install)"
  } else if (is.na(toplevel)) {
    "git finds no repository here, or refuses it"
  } else if (!at_root) {
    "this is not the repo root"
  } else if (!is.na(remote_name)) {
    paste0("the origin remote (", remote_name, ") is not named stac_<type>_bc")
  } else {
    "the repo has no origin remote"
  }
  if (!catalogue_name(remote_name) && catalogue_name(desc_name)) {
    stop("DESCRIPTION names a catalogue (", desc_name, "), whose sticker takes its name from ",
         "the origin remote, since the manifest can lag a rename; but ", no_remote,
         ". Fix that, or pass the type: Rscript data-raw/make_hexsticker.R <type>")
  }
  package_name <- if (catalogue_name(remote_name)) {
    remote_name
  } else if (!is.na(desc_name)) {
    desc_name
  } else {
    remote_name
  }
  if (is.na(package_name)) {
    stop(if (file.exists("DESCRIPTION")) "DESCRIPTION has no Package field" else "No DESCRIPTION",
         " in ", getwd(), ", and ", no_remote, ". Fix either; for a catalogue, pass the type: Rscript data-raw/make_hexsticker.R <type>")
  }

  if (catalogue_name(package_name)) catalogue_type <- sub("^stac[._](.+)[._]bc$", "\\1", package_name)
}
is_catalogue <- !is.na(catalogue_type)
if (is_catalogue) package_name <- paste(catalogue_type, "bc")

logo_url <- "https://raw.githubusercontent.com/NewGraphEnvironment/new_graphiti/main/assets/logos/logo_newgraph/WHITE/PNG/nge-icon_white.png"
logo_file <- "data-raw/nge-icon_white.png"
output_file <- "man/figures/logo.png"

if (!file.exists(logo_file)) {
  dir.create(dirname(logo_file), recursive = TRUE, showWarnings = FALSE)
  download.file(logo_url, logo_file, mode = "wb")
}

dir.create(dirname(output_file), recursive = TRUE, showWarnings = FALSE)

# hexSticker draws text through showtext, at showtext's own dpi rather than the device's:
# pin the value these PNGs were rendered with, or a session that set it first (the usual
# advice for showtext with ggsave(dpi =)) renders text that overruns the hexagon.
showtext::showtext_opts(dpi = 96)

# Scale font size by name length — short names (gq, ngr) get bigger text
p_size <- if (nchar(package_name) <= 3) 24 else if (nchar(package_name) <= 6) 18 else 16

# One draw for both sizes. `k` is dpi / 300: the text is sized at showtext's fixed dpi (above),
# not the device's, so at half the dpi the same size is twice as large against the hexagon and
# runs into the icon. Halve it with the dpi, and keep the large layout.
draw_sticker <- function(filename, dpi) {
  k <- dpi / 300
  if (is_catalogue) {
    s <- sticker(
      subplot = logo_file,
      package = "",
      s_x = 1, s_y = 1.08,
      s_width = 0.32, s_height = 0.32,
      h_fill = "black",
      h_color = "white",
      h_size = 1.2,
      filename = tempfile(fileext = ".png")   # sticker() always saves; the layers go on the returned plot
    ) +
      ggplot2::annotate("text", x = 1, y = 1.50, label = "stac", colour = "white",
                        family = "Helvetica", size = 10 * k) +
      ggplot2::annotate("text", x = 1, y = 0.62, label = package_name, colour = "white",
                        family = "Helvetica", fontface = "bold", size = 9 * k)
    save_sticker(filename, s, dpi = dpi)
  } else {
    sticker(
      subplot = logo_file,
      package = package_name,
      s_x = 1, s_y = 1.15,
      s_width = 0.45, s_height = 0.45,
      p_size = p_size * k,
      p_x = 1, p_y = 0.50,
      p_color = "white",
      p_family = "Helvetica",
      h_fill = "black",
      h_color = "white",
      h_size = 1.2,
      filename = filename,
      dpi = dpi
    )
  }
}

draw_sticker(output_file, 300)
message(package_name, " hex sticker -> ", output_file)

draw_sticker("man/figures/logo_small.png", 150)
message(package_name, " small logo -> man/figures/logo_small.png")
