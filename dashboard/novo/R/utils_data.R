# utils_data.R — camada de acesso a dados via DuckDB in-process.
# Le parquets locais como views read-only; queries via dbplyr (lazy) ou SQL.
# Limites de threads/memoria conservadores por env var (ambiente multi-tenant).

# Abre uma conexao DuckDB em memoria e registra as views sobre os parquets.
# Chamada uma unica vez na inicializacao do app (app.R).
get_db_connection <- function() {
  con <- DBI::dbConnect(duckdb::duckdb(), dbdir = ":memory:")

  # Limites conservadores — evitam OOM na maquina sem swap.
  DBI::dbExecute(con, sprintf("PRAGMA threads=%d", duckdb_threads()))
  DBI::dbExecute(con, sprintf("PRAGMA memory_limit='%s'", duckdb_memory()))

  compras_path <- compras_parquet_path()
  repasses_path <- repasses_parquet_path()

  if (!file.exists(compras_path)) {
    stop(
      "Parquet de compras nao encontrado em '", compras_path,
      "'. Rode data-raw/prepare_data.R primeiro.",
      call. = FALSE
    )
  }

  # Views read-only sobre os parquets. read_parquet nao modifica os arquivos.
  DBI::dbExecute(con, sprintf(
    "CREATE VIEW compras AS SELECT * FROM read_parquet('%s')", compras_path
  ))
  if (file.exists(repasses_path)) {
    DBI::dbExecute(con, sprintf(
      "CREATE VIEW repasses AS SELECT * FROM read_parquet('%s')", repasses_path
    ))
  }

  con
}

# tbl lazy (dbplyr) da view de compras.
tbl_compras <- function(con) {
  dplyr::tbl(con, "compras")
}

# tbl lazy (dbplyr) da view de repasses.
tbl_repasses <- function(con) {
  dplyr::tbl(con, "repasses")
}

# Indica se a view de repasses existe (base opcional).
has_repasses <- function(con) {
  "repasses" %in% DBI::dbListTables(con)
}

# ---------------------------------------------------------------------------
# Lookups distintos carregados uma vez na inicializacao (para popular filtros).
# ---------------------------------------------------------------------------

# Fontes de dados presentes na base, na ordem canonica de BASES.
lookup_bases <- function(con) {
  bases <- DBI::dbGetQuery(con, "SELECT DISTINCT base FROM compras")$base
  intersect(BASES, bases)
}

# UFs distintas na base de compras.
lookup_ufs <- function(con) {
  sort(DBI::dbGetQuery(con, "SELECT DISTINCT estado FROM compras WHERE estado IS NOT NULL")$estado)
}

# Intervalo [min, max] das datas de compra.
lookup_datas <- function(con) {
  d <- DBI::dbGetQuery(con, "SELECT MIN(data) AS min_d, MAX(data) AS max_d FROM compras")
  list(min = as.Date(d$min_d), max = as.Date(d$max_d))
}

# Medicamentos por base, ordenados por valor total (desc). Devolve data.frame
# com colunas base e medicamento (materializado; pequeno).
lookup_medicamentos <- function(con) {
  DBI::dbGetQuery(
    con,
    "SELECT base, medicamento, SUM(valor) AS valor_total
       FROM compras
      WHERE medicamento IS NOT NULL
      GROUP BY base, medicamento
      ORDER BY valor_total DESC"
  )
}

# GeoJSON das UFs como lista (para e_map_register do echarts4r). Cacheado em
# memoria de processo via <<- na primeira chamada.
.uf_geojson_cache <- NULL
uf_geojson <- function() {
  if (!is.null(.uf_geojson_cache)) {
    return(.uf_geojson_cache)
  }
  path <- uf_geojson_path()
  if (!file.exists(path)) {
    return(NULL)
  }
  geo <- jsonlite::read_json(path, simplifyVector = FALSE)
  .uf_geojson_cache <<- geo
  geo
}

# Encerra a conexao e o processo DuckDB associado.
disconnect_db <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    DBI::dbDisconnect(con, shutdown = TRUE)
  }
  invisible(NULL)
}
