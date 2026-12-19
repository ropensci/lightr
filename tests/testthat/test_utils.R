test_that("make_metadata follows the documented field order", {
  expect_identical(
    METADATA_FIELDS,
    c(
      "user",
      "datetime",
      "spec_model",
      "spec_ID",
      "white_inttime",
      "dark_inttime",
      "sample_inttime",
      "white_avgs",
      "dark_avgs",
      "sample_avgs",
      "white_boxcar",
      "dark_boxcar",
      "sample_boxcar"
    )
  )

  # Out of order
  metadata <- make_metadata(
    datetime = "2026-12-19 12:00:00",
    spec_model = "model",
    spec_ID = "id",
    white_inttime = "white time",
    dark_inttime = "dark time",
    user = "user",
    sample_inttime = "sample time",
    white_avgs = "white average",
    white_boxcar = "white boxcar",
    dark_avgs = "dark average",
    sample_avgs = "sample average",
    dark_boxcar = "dark boxcar",
    sample_boxcar = "sample boxcar"
  )

  expect_identical(
    metadata,
    setNames(
      c(
        "user",
        "2026-12-19 12:00:00",
        "model",
        "id",
        "white time",
        "dark time",
        "sample time",
        "white average",
        "dark average",
        "sample average",
        "white boxcar",
        "dark boxcar",
        "sample boxcar"
      ),
      METADATA_FIELDS
    )
  )
})

test_that("make_metadata handles defaults and validates fields", {
  expect_identical(
    make_metadata(),
    setNames(rep(NA_character_, 13), METADATA_FIELDS)
  )
  expect_identical(
    unname(make_metadata(user = "operator")[1]),
    "operator"
  )
  expect_identical(
    make_metadata(white_avgs = 64, sample_avgs = 32),
    setNames(
      c(
        rep(NA_character_, 7),
        "64",
        NA_character_,
        "32",
        rep(NA_character_, 3)
      ),
      METADATA_FIELDS
    )
  )
  expect_error(make_metadata(user = c("a", "b")), "length-one")
  expect_error(make_metadata(white = "partial"), "named exactly")
  expect_error(make_metadata(unknown = "value"), "named exactly")
  expect_error(make_metadata("positional"), "named exactly")
  duplicate_fields <- setNames(
    list("first", "second"),
    c("user", "user")
  )
  expect_error(
    do.call(make_metadata, duplicate_fields),
    "named exactly"
  )
})
