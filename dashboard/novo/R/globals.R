# globals.R — constantes, opcoes e configuracao global do painel.
# Unico arquivo em R/ onde library() e aceitavel.
# Toda cor usada em graficos/UI DEVE vir daqui; nada de hex hardcoded fora deste arquivo.

library(shiny)

options(scipen = 999)

# ---------------------------------------------------------------------------
# Metadados do painel (exibidos nas abas "Sobre" e "Notas Tecnicas")
# ---------------------------------------------------------------------------
APP_VERSION <- "3.0.0"
APP_UPDATED <- "jul/2026" # data da ultima atualizacao dos dados exibidos
APP_TITLE <- "Painel de Monitoramento do CEAF 1B"
APP_FAMILY <- "Producao e Assistencia" # familia tematica (Assistencia Farmaceutica)
APP_CONTACT <- "desid@saude.gov.br"
APP_CENTRAL_URL <- "https://10.60.154.150/centraldepaineis/"

# ---------------------------------------------------------------------------
# Paleta oficial — Manual de Comunicacao de Periodo de Defeso Eleitoral 2026.
# CEAF 1B pertence a familia "Producao e Assistencia" -> Azul Pantone 662 C.
# Trocar a paleta = editar este bloco + inst/www/css/custom.scss.
# ---------------------------------------------------------------------------
PALETTE <- list(
  primary        = "#302681", # Azul Pantone 662 C — cor institucional (Producao/Assistencia)
  primary_dark   = "#211A5C", # hovers, topo de barras
  primary_medium = "#005BAB", # Azul SUS Pantone 287 — series secundarias
  accent_green   = "#009440", # Verde SUS Pantone 7739 C — variacao positiva/economia
  accent_yellow  = "#FFCB00", # Amarelo Pantone 116 C — Classe B (ABC), alertas
  accent_orange  = "#E8792B", # auxiliar — previsao (Prophet)
  neutral        = "#575756", # Cinza Pantone Gray 11C — texto secundario
  negative       = "#B02A37", # auxiliar — Classe A (ABC), variacao negativa
  text           = "#000000", # Process Black C
  text_soft      = "#575756",
  bg             = "#FFFFFF",
  bg_soft        = "#F2F2F2",
  border         = "#DADADA"
)

# Cor institucional deste painel.
APP_COLOR <- PALETTE$primary

# Sequencia de cores para series categoricas em graficos (ordem de aplicacao).
CHART_SERIES_COLORS <- c(
  PALETTE$primary,
  PALETTE$primary_medium,
  PALETTE$accent_green,
  PALETTE$neutral,
  PALETTE$accent_yellow,
  PALETTE$accent_orange
)

# Cores da Classificacao ABC (Curva de Pareto). Fonte unica.
ABC_COLORS <- c(
  A = PALETTE$negative,     # itens que concentram o gasto (<= 80%)
  B = PALETTE$accent_yellow, # <= 95%
  C = PALETTE$accent_green   # cauda longa (<= 100%)
)

# Cores das series de previsao (Prophet).
FORECAST_COLORS <- c(
  historico = PALETTE$primary,
  previsao  = PALETTE$accent_orange
)

# ---------------------------------------------------------------------------
# Dominio dos dados (usado em filtros e validacao)
# ---------------------------------------------------------------------------
# Fontes de dados de compra publica (nao comparaveis entre si).
BASES <- c("LAI", "PNCP", "BPS")
BASE_PADRAO <- "LAI"

# Limites do coeficiente ABC (Pareto).
ABC_LIMITE_A <- 0.80
ABC_LIMITE_B <- 0.95

# ---------------------------------------------------------------------------
# Resolucao de arquivos em inst/ — funciona rodando de fonte (shiny::runApp,
# working dir = raiz do projeto) ou como pacote instalado.
# ---------------------------------------------------------------------------
app_sys <- function(...) {
  installed <- system.file(..., package = "painelCeaf1b")
  if (nzchar(installed)) installed else file.path("inst", ...)
}

# ---------------------------------------------------------------------------
# Camada de dados / DuckDB — limites conservadores por ser ambiente
# multi-tenant sem swap. Configuraveis por env var.
# ---------------------------------------------------------------------------
duckdb_threads <- function() {
  as.integer(Sys.getenv("DUCKDB_THREADS", "4"))
}

duckdb_memory <- function() {
  Sys.getenv("DUCKDB_MEMORY", "8GB")
}

# Diretorio de dados de producao (parquets). No MVP o app le de inst/data.
dashboards_data_dir <- function() {
  Sys.getenv("DASHBOARDS_DATA_DIR", "/mnt/data/dashboards_data/")
}

# Caminho efetivo dos parquets lidos pelo app. Em producao pode-se apontar
# DASHBOARDS_DATA_DIR para /mnt/data/dashboards_data.
compras_parquet_path <- function() {
  prod <- file.path(dashboards_data_dir(), "ceaf_1b", "compras.parquet")
  if (file.exists(prod)) prod else app_sys("data", "compras.parquet")
}

repasses_parquet_path <- function() {
  prod <- file.path(dashboards_data_dir(), "ceaf_1b", "repasses.parquet")
  if (file.exists(prod)) prod else app_sys("data", "repasses.parquet")
}

# GeoJSON das UFs (malha simplificada) para os mapas coropleticos (echarts4r).
uf_geojson_path <- function() {
  app_sys("data", "br_uf.geojson")
}

# Limite do cache reativo em disco (bindCache), em MB. Conservador.
CACHE_LIMIT_MB <- as.integer(Sys.getenv("APP_CACHE_LIMIT_MB", "500"))

# Diretorio de logs da aplicacao. Fallback para tempdir em desenvolvimento
# quando o caminho de producao nao existir/nao for gravavel.
app_log_dir <- function() {
  prod <- "/mnt/data/shiny-logs/ceaf_1b"
  if (dir.exists(prod) && file.access(prod, mode = 2) == 0) prod else tempdir()
}
