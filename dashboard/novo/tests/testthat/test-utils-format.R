# Formatacao pt-BR: milhar ".", decimal ",", moeda "R$", data dd/mm/aaaa.

test_that("format_number_br usa separadores pt-BR", {
  expect_equal(format_number_br(1234567.891, 2), "1.234.567,89")
  expect_equal(format_number_br(0, 0), "0")
  expect_equal(format_number_br(-1234.5, 1), "-1.234,5")
})

test_that("format_brl prefixa R$ e respeita as casas decimais", {
  expect_equal(format_brl(1234.5), "R$ 1.234,50")
  expect_equal(format_brl(1e6, digits = 0), "R$ 1.000.000")
})

test_that("format_brl_abbrev abrevia mil/mi/bi", {
  expect_equal(format_brl_abbrev(1.25e9), "R$ 1,2 bi")
  expect_equal(format_brl_abbrev(3.4e6), "R$ 3,4 mi")
  expect_equal(format_brl_abbrev(2500), "R$ 2,5 mil")
  expect_equal(format_brl_abbrev(12.3), "R$ 12,30")
})

test_that("format_percent_br anexa o sinal de percentual", {
  expect_equal(format_percent_br(12.34), "12,3%")
  expect_equal(format_percent_br(-5, 0), "-5%")
})

test_that("format_date_br e format_mes_ano_br usam o padrao pt-BR", {
  expect_equal(format_date_br(as.Date("2026-07-14")), "14/07/2026")
  expect_equal(format_mes_ano_br(as.Date("2026-07-14")), "jul/2026")
})

test_that("NA e preservado como NA_character_ em todas as funcoes", {
  expect_true(is.na(format_number_br(NA)))
  expect_true(is.na(format_brl(NA)))
  expect_true(is.na(format_brl_abbrev(NA)))
  expect_true(is.na(format_percent_br(NA)))
  expect_true(is.na(format_date_br(as.Date(NA))))
  expect_true(is.na(format_mes_ano_br(as.Date(NA))))
})

test_that("as funcoes sao vetorizadas", {
  expect_equal(format_brl(c(1000, 2000), 0), c("R$ 1.000", "R$ 2.000"))
  expect_equal(
    format_brl_abbrev(c(1e9, 1e6, NA)),
    c("R$ 1,0 bi", "R$ 1,0 mi", NA)
  )
})
