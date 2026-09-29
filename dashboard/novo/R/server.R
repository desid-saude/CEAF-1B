# server.R — montagem do server principal. Inicializa o logger e registra os
# modulos de cada aba, passando a conexao DuckDB e os metadados (lookups + geojson).

init_logger <- function() {
  dir <- app_log_dir()
  try(dir.create(dir, recursive = TRUE, showWarnings = FALSE), silent = TRUE)
  logfile <- file.path(dir, "app.log")
  try(logger::log_appender(logger::appender_file(logfile)), silent = TRUE)
  invisible(logfile)
}

app_server <- function(input, output, session, con, meta) {
  mod_visao_geral_server("visao_geral", con, meta)
  mod_previsao_server("previsao", con, meta)
  mod_precos_server("precos", con, meta)
  mod_economia_server("economia", con, meta)
  mod_fornecedores_server("fornecedores", con, meta)
  mod_concentracao_server("concentracao", con, meta)
  mod_comparativo_server("comparativo", con, meta)
  mod_repasses_server("repasses", con, meta)
  mod_notas_tecnicas_server("notas")
  mod_sobre_server("sobre")
}
