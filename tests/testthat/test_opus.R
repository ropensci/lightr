test_that("Bruker OPUS", {
  res <- lr_parse_brucker_opus(test.file("i1_sc.0"))

  expect_named(res, c("data", "metadata"))
  expect_s3_class(res$data, "data.frame")
  expect_named(res$data, c("wl", "dark", "white", "scope", "processed"))
  expect_identical(dim(res$data), c(2256L, 5L))
  expect_false(is.unsorted(res$data$wl))
  expect_identical(res$data$dark, rep(NA_real_, 2256L))
  expect_true(all(is.finite(res$data$processed)))
  expect_equal(
    unlist(res$data[1, c("wl", "white", "scope")]),
    c(
      wl = 148.51437711715698,
      white = 0.0006617341423407197,
      scope = 0.0004185698344372213
    )
  )
  expect_identical(res$data$processed, 100 * res$data$scope / res$data$white)
  expect_identical(
    res$metadata,
    setNames(
      c(
        "Administrator",
        "2020-10-29 14:15:16",
        "VERTEX 70",
        "1532",
        NA,
        NA,
        NA,
        "64",
        NA,
        "64",
        NA,
        NA,
        NA
      ),
      METADATA_FIELDS
    )
  )
  expect_identical(res, dispatch_parser(test.file("i1_sc.0")))
})

test_that("OPUS timestamps and invalid files", {
  expect_identical(
    opus_datetime("29/10/2020", "10:15:16.082 (GMT-4)"),
    "2020-10-29 14:15:16"
  )
  expect_identical(
    opus_datetime("29/10/2020", "10:15:16.082 (GMT+2)"),
    "2020-10-29 08:15:16"
  )
  expect_identical(
    opus_datetime("29/10/2020", "10:15:16.082"),
    "2020-10-29 10:15:16"
  )
  expect_identical(opus_datetime(NULL, NULL), NA_character_)

  invalid <- withr::local_tempfile(fileext = ".0")
  writeBin(raw(504), invalid, endian = "little")
  expect_error(lr_parse_brucker_opus(invalid), "Not a valid OPUS file")
})
