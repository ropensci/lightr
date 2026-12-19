test_that("Fallback", {
  expect_identical(
    lr_parse_generic(test.file("spec.csv"), sep = ","),
    dispatch_parser(test.file("spec.csv"), sep = ",")
  )

  expect_identical(
    lr_parse_oceanoptics_jdx(test.file("OceanOptics_period.jdx")),
    dispatch_parser(test.file("OceanOptics_period.jdx"))
  )

  expect_identical(
    lr_parse_oceanoptics_jaz(test.file("jazspec.jaz")),
    dispatch_parser(test.file("jazspec.jaz"))
  )

  expect_identical(
    lr_parse_oceanoptics_jazirrad(test.file("irrad.JazIrrad")),
    dispatch_parser(test.file("irrad.JazIrrad"))
  )

  expect_identical(
    lr_parse_avantes_roh(test.file("avantes_reflect.ROH")),
    dispatch_parser(test.file("avantes_reflect.ROH"))
  )

  expect_identical(
    lr_parse_avantes_trm(test.file("avantes_trans.TRM")),
    dispatch_parser(test.file("avantes_trans.TRM"))
  )

  expect_identical(
    lr_parse_avantes_ttt(test.file("avantes_export.ttt")),
    dispatch_parser(test.file("avantes_export.ttt"))
  )

  expect_identical(
    lr_parse_avantes_trt(test.file("avantes_export2.trt")),
    dispatch_parser(test.file("avantes_export2.trt"))
  )

  expect_identical(
    lr_parse_craic_spc(test.file("compare", "CRAIC", "CRAIC.spc")),
    dispatch_parser(test.file("compare", "CRAIC", "CRAIC.spc"))
  )

  expect_identical(
    lr_parse_avantes_rfl8(
      test.file("compare", "Avantes", "feather.RFL8"),
      specnum = 1
    ),
    dispatch_parser(
      test.file("compare", "Avantes", "feather.RFL8"),
      specnum = 1
    )
  )
})

test_that("Similar output for all parsers", {
  files <- list.files(test.file(), recursive = TRUE, include.dirs = TRUE)
  files <- files[!startsWith(files, "compare/")]
  files <- files[
    !tools::file_ext(files) %in%
      c("", "fail", "DRK", "REF", "Raw8", "IRR8", "zip")
  ]

  for (file in files) {
    res <- expect_silent(dispatch_parser(
      test.file(file),
      sep = ",",
      specnum = 1
    ))
    expect_length(res, 2)
    expect_named(res, c("data", "metadata"))
    expect_s3_class(res[[1]], "data.frame")
    expect_true(all(apply(res[[1]], 2, is.numeric)))
    expect_named(res[[1]], c("wl", "dark", "white", "scope", "processed"))
    expect_length(res[[2]], 13)
    expect_type(res[[2]], "character")
    expect_named(res[[2]], METADATA_FIELDS)
    expect_true(
      is.na(res[[2]][2]) ||
        grepl(
          "^\\d{4}\\-[01]\\d-[0123]\\d [012]\\d:[0-5]\\d:[0-5]\\d$",
          res[[2]][2]
        )
    )
  }
})
