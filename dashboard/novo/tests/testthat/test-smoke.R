# Smoke test: o app monta, as abas e filtros existem, os KPIs sao expostos e a
# conexao DuckDB abre/consulta/fecha. Sem navegador (browserless) para nao
# depender de Chrome/chromote no servidor.

# As verificacoes que tocam arquivos rodam com wd na raiz do projeto (os paths
# de inst/ e dos parquets sao relativos a raiz).

test_that("conexao DuckDB abre, consulta e fecha sem erro", {
  withr::local_dir(.proj_root)
  skip_if_not(
    file.exists(file.path("inst", "data", "compras.parquet")),
    "Parquet de compras ausente: rode data-raw/prepare_data.R"
  )
  con <- get_db_connection()
  expect_true(DBI::dbIsValid(con))

  n <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM compras")$n
  expect_gt(n, 0)

  cols <- DBI::dbListFields(con, "compras")
  expect_true(all(c(
    "data", "estado", "cnpj", "fornecedor", "catmat", "medicamento",
    "quantidade", "valor", "base"
  ) %in% cols))

  disconnect_db(con)
  expect_false(DBI::dbIsValid(con))
})

test_that("lookups devolvem os dominios usados nos filtros", {
  withr::local_dir(.proj_root)
  skip_if_not(
    file.exists(file.path("inst", "data", "compras.parquet")),
    "Parquet de compras ausente: rode data-raw/prepare_data.R"
  )
  con <- get_db_connection()
  on.exit(disconnect_db(con))

  expect_true(all(lookup_bases(con) %in% BASES))
  expect_gt(length(lookup_ufs(con)), 0)

  datas <- lookup_datas(con)
  expect_s3_class(datas$min, "Date")
  expect_lte(datas$min, datas$max)

  meds <- lookup_medicamentos(con)
  expect_true(all(c("base", "medicamento") %in% names(meds)))
  expect_gt(nrow(meds), 0)
})

test_that("build_query_compras aplica os filtros e nao vaza linhas", {
  withr::local_dir(.proj_root)
  skip_if_not(
    file.exists(file.path("inst", "data", "compras.parquet")),
    "Parquet de compras ausente: rode data-raw/prepare_data.R"
  )
  con <- get_db_connection()
  on.exit(disconnect_db(con))

  uf <- lookup_ufs(con)[1]
  q <- build_query_compras(con, list(base = BASE_PADRAO, ufs = uf))
  df <- as.data.frame(dplyr::collect(q))

  expect_true(all(df$base == BASE_PADRAO))
  expect_true(all(df$estado == uf))

  # Sem filtros: nao restringe nada.
  n_total <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM compras")$n
  n_livre <- nrow(as.data.frame(dplyr::collect(build_query_compras(con, list()))))
  expect_equal(n_livre, n_total)
})

test_that("app_ui monta e contem as abas dos quatro grupos de indicadores", {
  withr::local_dir(.proj_root)
  ui <- app_ui(fake_meta())
  html <- paste(as.character(ui), collapse = " ")

  abas <- c(
    "Visao Geral", "Previsao de Gastos", "Evolucao e Distribuicao",
    "Economia Potencial", "Perfil", "Concentracao de Mercado",
    "Gastos Estaduais", "Repasses Federais", "Notas Tecnicas", "Sobre"
  )
  for (aba in abas) {
    expect_match(html, aba, fixed = TRUE)
  }
})

test_that("a aba Visao Geral expoe filtros, KPIs e graficos", {
  html <- paste(as.character(mod_visao_geral_ui("vg", fake_meta())), collapse = " ")

  for (id in c("vg-base", "vg-datas", "vg-ufs", "vg-medicamentos", "vg-aplicar", "vg-limpar")) {
    expect_match(html, id, fixed = TRUE)
  }
  for (id in c("vg-kpi_gasto", "vg-kpi_itens", "vg-kpi_meds", "vg-kpi_compras")) {
    expect_match(html, id, fixed = TRUE)
  }
  expect_match(html, "vg-grafico_abc", fixed = TRUE)
  expect_match(html, "Gasto total", fixed = TRUE)
})

test_that("os demais modulos montam a UI sem erro", {
  meta <- fake_meta()
  uis <- list(
    mod_previsao_ui("p", meta),
    mod_precos_ui("pr", meta),
    mod_economia_ui("e", meta),
    mod_fornecedores_ui("f", meta),
    mod_concentracao_ui("c", meta),
    mod_comparativo_ui("cp", meta),
    mod_repasses_ui("r", meta),
    mod_notas_tecnicas_ui("n"),
    mod_sobre_ui("s")
  )
  for (ui in uis) {
    html <- paste(as.character(ui), collapse = " ")
    expect_gt(nchar(html), 0)
  }
})

test_that("a paleta institucional e a do CEAF 1B (familia Producao/Assistencia)", {
  expect_equal(APP_COLOR, PALETTE$primary)
  expect_equal(PALETTE$primary, "#302681") # Azul Pantone 662 C
  expect_true(all(names(ABC_COLORS) == c("A", "B", "C")))
  expect_length(CHART_SERIES_COLORS, 6)
})

test_that("o tema bslib compila com o custom.scss", {
  withr::local_dir(.proj_root)
  theme <- app_theme()
  expect_s3_class(theme, "bs_theme")
  # A compilacao do Sass e o que quebra se o SCSS referenciar variavel inexistente.
  css <- sass::sass_partial("body { color: $color-primary; }", theme)
  expect_match(as.character(css), "#302681", fixed = TRUE)
})
