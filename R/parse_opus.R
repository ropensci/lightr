#' Parse Bruker OPUS binary file
#'
#' Parse Bruker OPUS binary file (.0, .1, .2, etc. file extensions).
#' <https://www.bruker.com/en/products-and-solutions/infrared-and-raman/opus-spectroscopy-software.html>
#'
#' @inheritParams lr_parse_generic
#'
#' @inherit lr_parse_generic return
#'
#' @details
#' The sample and reference spectra are returned in the `scope` and `white`
#' columns, respectively. `processed` is their transmittance percentage. The
#' reference is interpolated onto the sample x-axis when necessary. Metadata
#' not available in OPUS files is returned as `NA`.
#'
#' @examples
#' res <- lr_parse_brucker_opus(
#'   system.file("testdata", "i1_sc.0", package = "lightr")
#' )
#' head(res$data)
#' res$metadata
#'
#' @importFrom stats approx
#' @export
#'
lr_parse_brucker_opus <- function(filename, ...) {
  f <- file(filename, "rb")
  on.exit(close(f))

  header <- readBin(f, "raw", n = 504L)
  if (
    length(header) < 504L ||
      !identical(header[1:4], as.raw(c(10, 10, 254, 254)))
  ) {
    stop("Not a valid OPUS file.", call. = FALSE)
  }

  blocks <- opus_blocks(f)
  sample_parameters <- blocks[["23"]]
  sample <- opus_spectrum(f, blocks[["7"]], sample_parameters)
  reference <- opus_spectrum(f, blocks[["11"]], blocks[["27"]])
  if (is.null(sample) || is.null(reference)) {
    stop("OPUS sample or reference spectrum not found.", call. = FALSE)
  }

  white <- approx(reference$x, reference$y, xout = sample$x)$y
  data <- data.frame(
    wl = sample$x,
    dark = NA_real_,
    white = white,
    scope = sample$y,
    processed = 100 * sample$y / white
  )
  data <- data[order(data$wl), ]

  # Flatten parameters; later blocks take precedence over earlier ones.
  shared <- unlist(unname(blocks))
  shared <- shared[!duplicated(names(shared), fromLast = TRUE)]
  metadata <- make_metadata(
    user = shared["CNM"],
    datetime = opus_datetime(sample_parameters$DAT, sample_parameters$TIM),
    spec_model = shared["INS"],
    spec_ID = shared["SRN"],
    white_avgs = shared["NSR"],
    sample_avgs = shared["NSS"]
  )

  list(data = data, metadata = metadata)
}

opus_uint <- function(bytes) {
  sum(as.numeric(bytes) * 256^(seq_along(bytes) - 1))
}

opus_directory <- function(f) {
  # Each entry describes a data type, a size in 32-bit words, and an offset.
  seek(f, 20L)
  n_blocks <- opus_uint(readBin(f, "raw", n = 4L))
  if (n_blocks < 1 || n_blocks > 40) {
    stop("Invalid OPUS directory.", call. = FALSE)
  }

  entries <- readBin(f, "raw", n = n_blocks * 12L)
  lapply(seq_len(n_blocks), function(i) {
    entry <- entries[(i - 1L) * 12L + 1:12]
    list(
      data_type = as.integer(entry[1L]),
      size = opus_uint(entry[5:8]),
      offset = opus_uint(entry[9:12])
    )
  })
}

opus_parameters <- function(bytes) {
  pos <- 0L
  parameters <- list()

  # Parameters have 8-byte headers and values padded to 32-bit boundaries.
  while (pos + 8L <= length(bytes)) {
    header <- bytes[pos + 1:8]
    tag <- intToUtf8(as.integer(header[1:3]))
    if (tag == "END") {
      break
    }
    if (!grepl("^[A-Z0-9]{3}$", tag)) {
      return(list())
    }

    type <- opus_uint(header[5:6])
    size <- 2L * opus_uint(header[7:8])
    if (pos + 8L + size > length(bytes)) {
      return(list())
    }
    value <- bytes[seq.int(pos + 9L, length.out = size)]
    parameters[[tag]] <- switch(
      as.character(type),
      "0" = opus_uint(value),
      "1" = readBin(value, "numeric", n = 1L, size = size, endian = "little"),
      intToUtf8(as.integer(value[value != as.raw(0)]))
    )
    pos <- pos + 8L + ceiling(size / 4L) * 4L
  }

  parameters
}

opus_blocks <- function(f) {
  blocks <- lapply(opus_directory(f), function(entry) {
    if (entry$data_type %in% c(7L, 11L, 15L)) {
      return(entry)
    }
    seek(f, entry$offset)
    parameters <- readBin(f, "raw", n = entry$size * 4L)
    c(entry, opus_parameters(parameters))
  })
  names(blocks) <- vapply(blocks, function(x) x$data_type, integer(1))
  blocks
}

opus_spectrum <- function(f, array, parameters) {
  if (
    is.null(array) || is.null(parameters$NPT) || parameters$NPT != array$size
  ) {
    return(NULL)
  }

  seek(f, array$offset)
  list(
    x = seq.int(parameters$FXV, parameters$LXV, length.out = parameters$NPT),
    y = readBin(f, "numeric", n = parameters$NPT, size = 4L, endian = "little")
  )
}

opus_datetime <- function(date, time) {
  if (is.null(date) || is.null(time)) {
    return(NA_character_)
  }

  has_offset <- grepl("\\(GMT[+-][0-9]+\\)", time)
  offset <- sub(".*\\(GMT([+-][0-9]+)\\).*", "\\1", time)
  time <- sub("\\..*$", "", time)
  time <- sub("\\s*\\(.*$", "", time)
  datetime <- as.POSIXct(
    paste(date, time),
    format = "%d/%m/%Y %H:%M:%S",
    tz = "UTC"
  )
  if (has_offset) {
    datetime <- datetime - as.integer(offset) * 3600
  }
  format(datetime, "%Y-%m-%d %H:%M:%S", tz = "UTC")
}
