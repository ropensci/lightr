uint_from_le_raw <- function(bytes) {
  if (!is.raw(bytes)) {
    stop("`bytes` must be a raw vector.", call. = FALSE)
  }
  sum(as.numeric(bytes) * 256^(seq.int(0L, along.with = bytes)))
}

METADATA_FIELDS <- c(
  "user",
  "datetime",
  "spec_model",
  "spec_ID",
  paste(c("white", "dark", "sample"), "inttime", sep = "_"),
  paste(c("white", "dark", "sample"), "avgs", sep = "_"),
  paste(c("white", "dark", "sample"), "boxcar", sep = "_")
)

#' @importFrom utils modifyList
make_metadata <- function(...) {
  values <- list(...)
  if (
    length(values) > 0L &&
      (is.null(names(values)) ||
        !all(names(values) %in% METADATA_FIELDS) ||
        anyDuplicated(names(values)))
  ) {
    stop("Metadata fields must be named exactly.", call. = FALSE)
  }
  if (any(lengths(values) > 1L)) {
    stop("Metadata fields must be length-one vectors.", call. = FALSE)
  }
  # regex extraction can give character(0)
  values <- values[lengths(values) > 0L]

  default <- setNames(
    as.list(rep(NA_character_, length(METADATA_FIELDS))),
    METADATA_FIELDS
  )
  values <- modifyList(default, values)
  vapply(values[METADATA_FIELDS], as.character, character(1))
}

convert_backward_tzdata <- function(tz) {
  # Convert timezones removed in tzdata 2024b.
  # This is a subset of what tzdata-backward is providing, based on cases we
  # could observe in test files. It can be expanded based on user feedback and
  # new test files.
  switch(
    tz,
    EST = "America/Panama",
    CET = "Europe/Brussels",
    CEST = "Europe/Brussels",
    CST = "America/Chicago",
    CDT = "America/Chicago",
    tz
  )
}

uncompress_spc_date <- function(compressed_date) {
  extract_spc_date_component <- function(bits) {
    components <- compressed_date %% 2^bits
    # nolint next: undesirable_operator_linter.
    compressed_date <<- compressed_date %/% 2^bits

    return(components)
  }
  minutes <- extract_spc_date_component(6)
  hour <- extract_spc_date_component(5)
  day <- extract_spc_date_component(5)
  month <- extract_spc_date_component(4)
  year <- compressed_date

  date <- sprintf(
    "%d-%02d-%02d %02d:%02d:00",
    year,
    month,
    day,
    hour,
    minutes
  )

  return(date)
}

`%||%` <- function(a, b) {
  # nolint next: coalesce_linter.
  if (!is.null(a)) a else b
}
