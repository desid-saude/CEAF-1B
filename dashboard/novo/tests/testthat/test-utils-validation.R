# Saneamento dos inputs de filtro: nada entra na query sem passar por aqui.

test_that("validate_base cai no padrao quando a fonte e invalida", {
  expect_equal(validate_base("PNCP"), "PNCP")
  expect_equal(validate_base("INEXISTENTE"), BASE_PADRAO)
  expect_equal(validate_base(NULL), BASE_PADRAO)
  expect_equal(validate_base(NA), BASE_PADRAO)
  expect_equal(validate_base(c("LAI", "BPS")), BASE_PADRAO) # so aceita 1
})

test_that("validate_multiselect intersecta com o permitido; vazio = todos", {
  expect_equal(validate_multiselect(c("SP", "XX"), c("SP", "DF")), "SP")
  expect_equal(validate_multiselect(NULL, c("SP", "DF")), character(0))
  expect_equal(validate_multiselect(character(0), c("SP")), character(0))
})

test_that("validate_date_range normaliza e inverte intervalos trocados", {
  limites <- list(min = as.Date("2019-01-01"), max = as.Date("2024-12-31"))

  expect_equal(
    validate_date_range(c(as.Date("2020-05-01"), as.Date("2021-05-01")), limites),
    c(as.Date("2020-05-01"), as.Date("2021-05-01"))
  )
  # Inicio > fim: devolve ordenado.
  expect_equal(
    validate_date_range(c(as.Date("2021-05-01"), as.Date("2020-05-01")), limites),
    c(as.Date("2020-05-01"), as.Date("2021-05-01"))
  )
  # Invalido/ausente: intervalo cheio.
  expect_equal(validate_date_range(NULL, limites), c(limites$min, limites$max))
  expect_equal(
    validate_date_range(c(as.Date(NA), as.Date(NA)), limites),
    c(limites$min, limites$max)
  )
})

test_that("validate_ano trata 'Todos' como ausencia de filtro", {
  expect_true(is.na(validate_ano("Todos")))
  expect_true(is.na(validate_ano(NULL)))
  expect_equal(validate_ano("2023"), 2023L)
  expect_equal(validate_ano(2023), 2023L)
})

test_that("selecao_valida preserva a escolha atual se ainda existir", {
  expect_equal(selecao_valida("SP", c("DF", "SP")), "SP")
  expect_equal(selecao_valida("XX", c("DF", "SP")), "DF") # cai no primeiro
  expect_null(selecao_valida("SP", character(0)))
})
