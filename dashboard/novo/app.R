# app.R — entry point do painel CEAF 1B. Carrega o codigo de R/, inicializa a
# camada de dados DuckDB uma unica vez, monta os metadados (lookups + geojson)
# e sobe o app Shiny.
#
# Rodar em desenvolvimento:  shiny::runApp()
# Pre-requisito: rode data-raw/prepare_data.R para gerar os parquets/GeoJSON.

# Carregamento explicito e ordenado de R/ (globals primeiro). Desligamos o
# autoload do Shiny para garantir a ordem na inicializacao.
options(shiny.autoload.r = FALSE)

local({
  r_dir <- "R"
  arquivos <- list.files(r_dir, pattern = "\\.R$", full.names = TRUE)
  globals <- file.path(r_dir, "globals.R")
  ordem <- c(globals, setdiff(arquivos, globals))
  for (f in ordem) source(f, encoding = "UTF-8")
})

# Localizacao pt-BR para datas (compativel com Amazon Linux 2023).
try(Sys.setlocale("LC_TIME", "pt_BR.utf8"), silent = TRUE)

# Assets estaticos de inst/www servidos sob /assets.
shiny::addResourcePath("assets", app_sys("www"))

init_logger()

# Conexao DuckDB unica por processo (reaproveitada entre sessoes).
con <- get_db_connection()

# Metadados carregados uma vez (lookups para filtros + malha geografica).
meta <- list(
  bases = lookup_bases(con),
  ufs = lookup_ufs(con),
  datas = lookup_datas(con),
  meds = lookup_medicamentos(con),
  geojson = uf_geojson()
)

# Encerra a conexao quando o app parar.
shiny::onStop(function() disconnect_db(con))

shiny::shinyApp(
  ui = app_ui(meta),
  server = function(input, output, session) {
    app_server(input, output, session, con, meta)
  }
)
