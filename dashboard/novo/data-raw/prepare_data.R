# prepare_data.R — prepara os dados do painel CEAF 1B para a camada DuckDB.
# Converte as bases CSV (compras e repasses) em parquet e a malha de UFs
# (mapa_brasil_leve.rds) em GeoJSON, gravando tudo em inst/data/.
#
# Rodar da raiz do projeto:  Rscript data-raw/prepare_data.R
#
# A fonte padrao e a pasta df/ do painel legado (dashboard_ceaf), irma deste
# projeto. Sobrescreva via env var CEAF_SOURCE_DIR se necessario.

suppressPackageStartupMessages({
  library(arrow)
  library(lubridate)
})

source(file.path("R", "globals.R"))

# ---------------------------------------------------------------------------
# Localizacao dos arquivos de origem
# ---------------------------------------------------------------------------
source_dir <- Sys.getenv("CEAF_SOURCE_DIR", "")
if (!nzchar(source_dir)) {
  candidatos <- c(
    file.path("..", "dashboard_ceaf", "df"),
    file.path("data-raw", "source")
  )
  source_dir <- candidatos[which(dir.exists(candidatos))[1]]
}
if (is.na(source_dir) || !dir.exists(source_dir)) {
  stop(
    "Diretorio de origem nao encontrado. Aponte CEAF_SOURCE_DIR para a pasta ",
    "que contem base_completa.csv, repasses.csv e mapa_brasil_leve.rds.",
    call. = FALSE
  )
}
message("Origem dos dados: ", normalizePath(source_dir))

out_dir <- file.path("inst", "data")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---------------------------------------------------------------------------
# 1. Base de compras (base_completa.csv) -> compras.parquet
# ---------------------------------------------------------------------------
compras_csv <- file.path(source_dir, "base_completa.csv")
if (!file.exists(compras_csv)) stop("base_completa.csv nao encontrado em ", source_dir)

compras <- utils::read.csv(compras_csv, stringsAsFactors = FALSE, encoding = "UTF-8")

# Colunas esperadas: Data, Estado, CNPJ, Fornecedor, CATMAT, Medicamento,
# Apresentacao, Quantidade, Valor, Base, Populacao (+ coluna de indice).
compras <- data.frame(
  data          = as.Date(parse_date_time(compras$Data, orders = c("ymd", "dmy", "mdy"))),
  estado        = as.character(compras$Estado),
  cnpj          = as.character(compras$CNPJ),
  fornecedor    = as.character(compras$Fornecedor),
  catmat        = as.character(compras$CATMAT),
  medicamento   = as.character(compras$Medicamento),
  apresentacao  = as.character(compras$Apresentacao),
  quantidade    = suppressWarnings(as.numeric(gsub(",", ".", as.character(compras$Quantidade)))),
  valor         = suppressWarnings(as.numeric(gsub(",", ".", as.character(compras$Valor)))),
  base          = as.character(compras$Base),
  populacao     = suppressWarnings(as.numeric(compras$Populacao)),
  stringsAsFactors = FALSE
)
compras <- compras[!is.na(compras$data), , drop = FALSE]

arrow::write_parquet(compras, file.path(out_dir, "compras.parquet"))
message(sprintf("OK: compras.parquet (%d linhas)", nrow(compras)))

# ---------------------------------------------------------------------------
# 2. Base de repasses (repasses.csv) -> repasses.parquet
# ---------------------------------------------------------------------------
repasses_csv <- file.path(source_dir, "repasses.csv")
if (file.exists(repasses_csv)) {
  rep <- utils::read.csv(repasses_csv, stringsAsFactors = FALSE, encoding = "UTF-8")
  rep <- data.frame(
    ano          = suppressWarnings(as.integer(rep$Ano)),
    estado       = toupper(trimws(as.character(rep$Estado))),
    medicamento  = trimws(as.character(rep$Medicamento)),
    apresentacao = as.character(rep$Apresentacao),
    valor        = suppressWarnings(as.numeric(rep$Valor)),
    stringsAsFactors = FALSE
  )
  rep <- rep[!is.na(rep$ano), , drop = FALSE]
  arrow::write_parquet(rep, file.path(out_dir, "repasses.parquet"))
  message(sprintf("OK: repasses.parquet (%d linhas)", nrow(rep)))
} else {
  message("AVISO: repasses.csv ausente; a aba Repasses Federais ficara vazia.")
}

# ---------------------------------------------------------------------------
# 3. Malha de UFs (mapa_brasil_leve.rds) -> br_uf.geojson
#    Propriedade `name` = sigla da UF (casa com a coluna estado das bases).
# ---------------------------------------------------------------------------
mapa_rds <- file.path(source_dir, "mapa_brasil_leve.rds")
if (file.exists(mapa_rds)) {
  ok <- requireNamespace("sf", quietly = TRUE)
  if (!ok) {
    message("AVISO: pacote 'sf' indisponivel; GeoJSON nao gerado (mapas ficarao indisponiveis).")
  } else {
    malha <- readRDS(mapa_rds)
    # A malha tem abbrev_state (sigla) e name_state (nome). echarts casa por `name`.
    malha$name <- malha$abbrev_state
    geojson_path <- file.path(out_dir, "br_uf.geojson")
    if (file.exists(geojson_path)) file.remove(geojson_path)
    sf::st_write(
      malha[, c("name", "abbrev_state", "name_state")],
      geojson_path, driver = "GeoJSON", quiet = TRUE
    )
    message("OK: br_uf.geojson")
  }
} else {
  message("AVISO: mapa_brasil_leve.rds ausente; mapas coropleticos ficarao indisponiveis.")
}

message("Concluido.")
