# Builds the course map on orientation.qmd.
# Reads the lecture sources, finds every `#` section and `##` slide, and turns the
# hand-written topic map (R/orientation-map.yml) into nested HTML with links to the
# notes page and the slide deck. Run from orientation.qmd; see README "Orientation page".

suppressPackageStartupMessages({
  library(yaml)
  library(htmltools)
})

# ---- headings ---------------------------------------------------------------

# Strip markdown down to the plain text Pandoc uses for an identifier.
heading_plain <- function(x) {
  x <- sub("\\s*\\{[^}]*\\}\\s*$", "", x)            # trailing {.smaller}
  x <- gsub("\\[([^]]*)\\]\\{[^}]*\\}", "\\1", x)    # [Duncan]{.en}
  x <- gsub("`([^`]*)`", "\\1", x)                   # `code`
  gsub("\\$([^$]*)\\$", "\\1", x)                    # $math$ (TeX kept as text)
}

# Pandoc's auto_identifiers: lower case, keep letters/digits/_-. and spaces,
# words joined by "-", drop everything before the first letter.
pandoc_id <- function(x) {
  x <- tolower(heading_plain(x))
  x <- gsub("[^\\p{L}\\p{N}_ .\\-]", "", x, perl = TRUE)
  x <- paste(strsplit(trimws(x), "\\s+")[[1]], collapse = "-")
  x <- sub("^[^\\p{L}]*", "", x, perl = TRUE)
  if (x == "") "section" else x
}

# Inline TeX, just enough for the headings in this course.
tex_to_html <- function(x) {
  greek <- c(sigma = "σ", tau = "τ", chi = "χ", eta = "η", beta = "β", alpha = "α",
             mu = "μ", lambda = "λ")
  x <- gsub("\\\\text\\{([^}]*)\\}", "\\1", x)
  x <- gsub("\\\\sqrt\\{([^}]*)\\}", "√(\\1)", x)
  x <- gsub("\\\\sum\\s*", "Σ", x)
  for (g in names(greek)) x <- gsub(paste0("\\\\", g), greek[[g]], x)
  x <- gsub("\\^\\{([^}]*)\\}", "<sup>\\1</sup>", x)
  x <- gsub("_\\{([^}]*)\\}", "<sub>\\1</sub>", x)
  x <- gsub("\\^(.)", "<sup>\\1</sup>", x)
  x <- gsub("_(.)", "<sub>\\1</sub>", x)
  x <- gsub("-", "−", x, fixed = TRUE)
  paste0('<span class="om-math">', x, "</span>")
}

# Heading markdown -> display HTML (attributes dropped, English and math kept LTR).
heading_html <- function(x) {
  x <- sub("\\s*\\{[^}]*\\}\\s*$", "", x)
  x <- htmlEscape(x)
  x <- gsub("\\[([^]]*)\\]\\{\\.en\\}", '<span class="en">\\1</span>', x)
  x <- gsub("\\[([^]]*)\\]\\{[^}]*\\}", "\\1", x)
  x <- gsub("`([^`]*)`", "<code>\\1</code>", x)
  m <- gregexpr("\\$[^$]*\\$", x)
  regmatches(x, m) <- lapply(regmatches(x, m), function(v)
    vapply(v, function(s) tex_to_html(substr(s, 2, nchar(s) - 1)), ""))
  x
}

# Plain text with inline $math$ and `code` -> HTML (the topic refreshers).
text_html <- function(x) {
  if (is.null(x) || !nzchar(x)) return("")
  x <- htmlEscape(x)
  x <- gsub("`([^`]*)`", "<code>\\1</code>", x)
  m <- gregexpr("\\$[^$]*\\$", x)
  regmatches(x, m) <- lapply(regmatches(x, m), function(v)
    vapply(v, function(s) tex_to_html(substr(s, 2, nchar(s) - 1)), ""))
  x
}

# Slide kinds, guessed from the heading text. Used for the badges and filters.
slide_kinds <- function(plain) {
  k <- character()
  if (grepl("תרגיל|^שאלה|^שאלות|^פתרון|^תשובה|השלימו|^השאלות", plain)) k <- c(k, "exercise")
  if (grepl("דוגמה|דוגמת|^השאלה:|^הסיפור|מחקר אמיתי", plain)) k <- c(k, "example")
  if (grepl("ידני|ביד|^חישוב", plain)) k <- c(k, "hand")
  if (grepl("ב-R|\\bR$|פלט|prcomp|glm\\(|step\\(|Error\\(", plain)) k <- c(k, "r")
  if (grepl("מה לקחת|^סיכום|מה יכול להשתבש|מלכודות", plain)) k <- c(k, "summary")
  k
}

# One lecture -> data frame of its `#`/`##` headings (outside code chunks).
parse_lecture <- function(file) {
  lines <- readLines(file, encoding = "UTF-8", warn = FALSE)
  front <- which(lines == "---")[1:2]
  meta <- yaml.load(paste(lines[(front[1] + 1):(front[2] - 1)], collapse = "\n"))
  body <- seq_along(lines) > front[2]
  in_code <- FALSE
  divs <- logical()   # open ::: divs; TRUE = hidden from the slides
  rows <- list()
  for (i in which(body)) {
    l <- lines[i]
    if (grepl("^\\s*```", l)) { in_code <- !in_code; next }
    if (in_code) next
    if (grepl("^:{3,}\\s*$", l)) { divs <- head(divs, -1); next }
    if (grepl("^:{3,}\\s*\\S", l)) {
      divs <- c(divs, grepl("content-hidden", l) && grepl("revealjs", l))
      next
    }
    if (grepl("^#{1,2} ", l)) {
      level <- nchar(sub(" .*", "", l))
      raw <- sub("^#{1,2} ", "", l)
      rows[[length(rows) + 1]] <- data.frame(level = level, raw = raw,
                                             notes_only = any(divs), stringsAsFactors = FALSE)
    }
  }
  h <- do.call(rbind, rows)
  # Pandoc de-duplicates repeated ids on a page with -1, -2, ...
  ids <- vapply(h$raw, pandoc_id, "", USE.NAMES = FALSE)
  seen <- list()
  for (j in seq_along(ids)) {
    n <- seen[[ids[j]]]
    seen[[ids[j]]] <- if (is.null(n)) 0 else n + 1
    if (!is.null(n)) ids[j] <- paste0(ids[j], "-", n + 1)
  }
  h$id <- ids
  # The `#` section each heading belongs to ("" = before the first section).
  sec <- ""
  h$section <- vapply(seq_len(nrow(h)), function(j) {
    if (h$level[j] == 1) sec <<- h$raw[j]
    sec
  }, "")
  slug <- sub("\\.qmd$", "", basename(file))
  list(slug = slug, num = sub("-.*", "", slug), title = meta$title,
       notes = paste0("lectures/", slug, ".qmd"),
       slides = paste0("lectures/", slug, "-slides.html"),
       headings = h)
}

# ---- map --------------------------------------------------------------------

kind_label <- c(example = "דוגמה", exercise = "תרגיל", hand = "חישוב ביד",
                r = "פלט R", summary = "סיכום")

# Resolve one ref ("05: # heading", "10: intro", "02: all") to its lecture and slides.
resolve_ref <- function(ref, lectures) {
  num <- sub(":.*", "", ref)
  what <- trimws(sub("^[^:]*:", "", ref))
  lec <- lectures[[num]]
  if (is.null(lec)) stop("orientation map: no lecture ", num, " (ref: ", ref, ")")
  h <- lec$headings
  if (what == "all") {
    rows <- h[h$level == 2, ]
    anchor <- ""
  } else if (what == "intro") {
    rows <- h[h$section == "" & h$level == 2, ]
    anchor <- if (nrow(rows)) rows$id[1] else ""
  } else {
    sec <- sub("^#\\s*", "", what)
    hit <- which(h$level == 1 & h$raw == sec)
    if (!length(hit)) stop("orientation map: section not found in lecture ", num, ": ", sec)
    anchor <- h$id[hit[1]]
    rows <- h[h$level == 2 & h$section == sec, ]
  }
  list(lec = lec, anchor = anchor, rows = rows, used = if (what %in% c("all", "intro")) what else sec)
}

lec_link <- function(lec, anchor, slides = FALSE) {
  if (slides) paste0(lec$slides, if (nzchar(anchor)) paste0("#/", anchor) else "")
  else paste0(lec$notes, if (nzchar(anchor)) paste0("#", anchor) else "")
}

slide_li <- function(r, lec) {
  plain <- heading_plain(r$raw)
  kinds <- slide_kinds(plain)
  badges <- paste0(vapply(kinds, function(k)
    sprintf('<span class="om-badge om-%s">%s</span>', k, kind_label[[k]]), ""), collapse = "")
  deck <- if (r$notes_only) '<span class="om-notes-only">בדף הסיכום בלבד</span>' else
    sprintf(paste0('<a class="om-deck" href="%s" title="פתיחה במצגת" aria-label="פתיחה במצגת">',
                   '<i class="bi bi-easel"></i></a>'), lec_link(lec, r$id, TRUE))
  sprintf('<li class="om-slide" data-kinds="%s" data-search="%s"><a href="%s">%s</a>%s%s</li>',
          paste(kinds, collapse = " "), htmlEscape(tolower(plain), TRUE),
          lec_link(lec, r$id), heading_html(r$raw), badges, deck)
}

topic_html <- function(t, lectures) {
  refs <- lapply(t$refs, resolve_ref, lectures = lectures)
  main <- refs[[1]]
  # Slides come from every ref in the first ref's lecture; other lectures get a chip only.
  same <- Filter(function(r) r$lec$num == main$lec$num, refs)
  rows <- do.call(rbind, lapply(same, function(r) r$rows))
  slides <- paste(vapply(seq_len(nrow(rows)), function(j)
    slide_li(rows[j, ], main$lec), ""), collapse = "\n")
  # One chip per lecture that teaches this topic; the first one is where the slides come from.
  nums <- unique(vapply(refs, function(r) r$lec$num, ""))
  chips <- paste(vapply(nums, function(n) {
    r <- refs[[which(vapply(refs, function(r) r$lec$num, "") == n)[1]]]
    sprintf('<a class="om-chip" href="%s" title="%s">הרצאה %s</a>',
            lec_link(r$lec, r$anchor), htmlEscape(r$lec$title, TRUE), as.integer(n))
  }, ""), collapse = "")
  also <- if (length(nums) > 1)
    sprintf('<p class="om-also">השקפים כאן מהרצאה %s, שבה הנושא מופיע במלואו.</p>',
            as.integer(nums[1])) else ""
  # Short refresher: a hover card on the closed topic, and a box at the top of the open one.
  ex <- text_html(t$explain)
  notes <- lec_link(main$lec, main$anchor)
  pop <- if (nzchar(ex)) sprintf('<span class="om-pop" role="tooltip"><strong>תזכורת קצרה</strong>%s</span>', ex) else ""
  box <- if (nzchar(ex)) sprintf(paste0('<div class="om-explain"><strong>תזכורת קצרה</strong> %s ',
                                        '<a href="%s">להסבר המלא בדף הסיכום ←</a></div>'), ex, notes) else ""
  sprintf(paste0('<details class="om-topic" data-search="%s">',
                 '<summary><span class="om-topic-name">%s</span>',
                 '<span class="om-chips">%s</span>',
                 '<span class="om-count">%d שקפים</span>%s</summary>',
                 '<p class="om-q">%s</p>%s%s<ol class="om-slides">%s</ol></details>'),
          htmlEscape(tolower(paste(t$name, t$q, t$explain)), TRUE), htmlEscape(t$name), chips,
          nrow(rows), pop, htmlEscape(t$q), box, also, slides)
}

build_orientation <- function(map_file, lecture_dir, pal) {
  map <- yaml.load_file(map_file)
  files <- list.files(lecture_dir, pattern = "^[0-9]{2}-.*\\.qmd$", full.names = TRUE)
  lectures <- lapply(files, parse_lecture)
  names(lectures) <- vapply(lectures, function(l) l$num, "")

  # Every `#` section of every lecture must be on the map, so the map can't fall behind.
  used <- unlist(lapply(map$blocks, function(b) lapply(b$topics, function(t)
    vapply(t$refs, function(r) { x <- resolve_ref(r, lectures)
      paste(x$lec$num, x$used, sep = "|") }, ""))))
  missing <- unlist(lapply(lectures, function(l) {
    s <- unique(l$headings$raw[l$headings$level == 1])
    k <- paste(l$num, s, sep = "|")
    s[!(k %in% used) & !(paste(l$num, "all", sep = "|") %in% used)]
  }))
  if (length(missing))
    stop("orientation map: sections missing from R/orientation-map.yml:\n",
         paste0("  ", names(missing), ": ", missing, collapse = "\n"))

  cols <- unname(pal[c("primary", "accent", "green", "yellow", "sky", "purple", "grey")])
  blocks <- vapply(seq_along(map$blocks), function(i) {
    b <- map$blocks[[i]]
    col <- cols[(i - 1) %% length(cols) + 1]
    topics <- if (length(b$topics))
      paste(vapply(b$topics, topic_html, "", lectures = lectures), collapse = "\n")
    else '<p class="om-soon">החומר יעלה לאתר אחרי ההרצאה.</p>'
    sprintf(paste0('<details class="om-block" id="block-%d" style="--om-c:%s" data-search="%s">',
                   '<summary><span class="om-num">%d</span><span class="om-block-name">%s</span>',
                   '<span class="om-block-q">%s</span></summary>',
                   '<div class="om-topics">%s</div></details>'),
            i, col, htmlEscape(tolower(paste(b$name, b$q)), TRUE), i,
            htmlEscape(b$name), htmlEscape(b$q), topics)
  }, "")

  cards <- vapply(seq_along(map$blocks), function(i) {
    b <- map$blocks[[i]]
    col <- cols[(i - 1) %% length(cols) + 1]
    sprintf(paste0('<a class="om-card" href="#block-%d" data-block="block-%d" style="--om-c:%s">',
                   '<span class="om-num">%d</span><strong>%s</strong><span>%s</span>',
                   '<span class="om-card-lec">%s</span></a>'),
            i, i, col, i, htmlEscape(b$name), htmlEscape(b$q), htmlEscape(b$lectures))
  }, "")

  paste0('<div class="om-cards">', paste(cards, collapse = ""), "</div>\n",
         '<div class="om-tools">',
         '<input type="search" id="om-search" class="form-control form-control-sm" ',
         'placeholder="חיפוש נושא או שקף (למשל: Tukey, אינטראקציה, ROC)" aria-label="חיפוש">',
         '<div class="om-filters" role="group" aria-label="סינון לפי סוג שקף">',
         '<button type="button" class="om-filter active" data-kind="">הכול</button>',
         paste0(sprintf('<button type="button" class="om-filter om-%s" data-kind="%s">%s</button>',
                        names(kind_label), names(kind_label), kind_label), collapse = ""),
         "</div>",
         '<div class="om-expand"><button type="button" id="om-open" class="btn btn-sm btn-outline-secondary">פתיחת הכול</button>',
         '<button type="button" id="om-close" class="btn btn-sm btn-outline-secondary">סגירת הכול</button></div>',
         '<p id="om-status" class="om-status" aria-live="polite"></p>',
         "</div>\n",
         '<div class="om-tree">', paste(blocks, collapse = "\n"), "</div>")
}
