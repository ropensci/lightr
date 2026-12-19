#' Parse Avantes converted file
#'
#' Parse Avantes converted file.
#' <https://www.avantes.com/products/spectrometers/>
#'
#' @inheritParams lr_parse_generic
#'
#' @inherit lr_parse_generic return details
#'
#' @examples
#' res_ttt <- lr_parse_avantes_ttt(
#'   system.file("testdata", "avantes_export.ttt", package = "lightr")
#' )
#' head(res_ttt$data)
#' res_ttt$metadata
#'
#' res_trt <- lr_parse_avantes_trt(
#'   system.file("testdata", "avantes_export2.trt", package = "lightr")
#' )
#' head(res_trt$data)
#' res_trt$metadata
#'
#' @importFrom utils read.table
#' @export
#'
lr_parse_avantes_ttt <- function(filename, ...) {
  # FIXME: grep to find appropriate lines instead of relying on fixed indices

  content <- readLines(filename, skipNul = TRUE)

  author <- NA_character_

  # nolint start
  # FIXME: from what I understand, this "timestamp" is arbitrary since it
  # represents the 10*microsecond units since last reset and we don't know
  # when last reset occurred
  #
  # savetime <- grep("^Timestamp", content, value = TRUE)
  # savetime <- gsub("^Timestamp \\[.+\\]([[:digit:]]+)$", "\\1", savetime)
  # if (length(savetime)==0) {
  #   savetime <- NA_character_
  # }
  # nolint end
  savetime <- NA_character_

  specmodel <- NA_character_
  inttime <- sub("^Integration time: ([[:graph:]]+) ms$", "\\1", content[2])
  average <- sub("^Average: ([[:digit:]]+) scans$", "\\1", content[3])
  # 34 is the length of "Nr of pixels used for smoothing: " + 1
  boxcar <- substring(
    content[4],
    34L
  )

  # The ID is also sometimes included in the first line (comment line) but not
  # always so it's better not to rely on this.
  specID <- sub("^.*: ([[:alnum:]]{9}).*$", "\\1", content[5])

  # Avantes does not allow different values between measurements
  dark_inttime <- white_inttime <- scope_inttime <- inttime
  dark_average <- white_average <- scope_average <- average
  dark_boxcar <- white_boxcar <- scope_boxcar <- boxcar

  metadata <- make_metadata(
    user = author,
    datetime = savetime,
    spec_model = specmodel,
    spec_ID = specID,
    white_inttime = white_inttime,
    dark_inttime = dark_inttime,
    sample_inttime = scope_inttime,
    white_avgs = white_average,
    dark_avgs = dark_average,
    sample_avgs = scope_average,
    white_boxcar = white_boxcar,
    dark_boxcar = dark_boxcar,
    sample_boxcar = scope_boxcar
  )

  data_ind <- grep("^([[:digit:];.,-])+$", content)
  data_lines <- content[data_ind]

  # Fix decimal for non-English files
  data_lines <- gsub(",", ".", data_lines, fixed = TRUE)

  data <- read.table(text = data_lines, sep = ";", colClasses = "numeric")

  colnames(data) <- strsplit(content[data_ind[1] - 2], ";", fixed = TRUE)[[1]]

  # Remove trailing whitespaces in names
  colnames(data) <- sub("[[:space:]]+$", "", colnames(data))

  cornames <- c(
    wl = "Wave",
    dark = "Dark",
    white = "Ref",
    scope = "Sample",
    processed = "Transmittance"
  )

  data_final <- setNames(
    as.data.frame(matrix(NA_real_, nrow = nrow(data), ncol = 5)),
    names(cornames)
  )

  data_final[match(colnames(data), cornames)] <- data

  return(list(data = data_final, metadata = metadata))
}

#' @rdname lr_parse_avantes_ttt
#'
#' @export
#'
lr_parse_avantes_trt <- lr_parse_avantes_ttt
