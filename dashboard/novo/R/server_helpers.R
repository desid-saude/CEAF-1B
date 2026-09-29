# server_helpers.R — helpers de server: construcao de query e aplicacao de
# filtros sobre a camada DuckDB (lazy via dbplyr), coleta segura, formatadores
# JS pt-BR para echarts4r e utilitario do mapa coropletico.

# ---------------------------------------------------------------------------
# Query lazy da view de compras aplicando os filtros informados. `filtros` e
# uma lista com quaisquer dos campos:
#   base (chr, 1)         -> filtra a fonte de dados
#   datas (Date[2])       -> intervalo [inicio, fim] em compras.data
#   ano (int, 1)          -> exercicio (year(data)); NA = sem filtro
#   ufs (chr[])           -> compras.estado
#   medicamentos (chr[])  -> compras.medicamento
#   catmat (chr[])        -> compras.catmat
#   fornecedor_valido (lgl) -> exige fornecedor nao nulo/nao vazio
# Campos ausentes ou vazios nao filtram.
# ---------------------------------------------------------------------------
build_query_compras <- function(con, filtros = list()) {
  q <- tbl_compras(con)

  if (!is.null(filtros$base) && length(filtros$base) == 1L && !is.na(filtros$base)) {
    base <- as.character(filtros$base)
    q <- dplyr::filter(q, .data$base == !!base)
  }
  if (!is.null(filtros$datas) && length(filtros$datas) == 2L && !any(is.na(filtros$datas))) {
    lo <- as.Date(filtros$datas[1])
    hi <- as.Date(filtros$datas[2])
    q <- dplyr::filter(q, .data$data >= !!lo, .data$data <= !!hi)
  }
  if (!is.null(filtros$ano) && length(filtros$ano) == 1L && !is.na(filtros$ano)) {
    ano <- as.integer(filtros$ano)
    q <- dplyr::filter(q, lubridate::year(.data$data) == !!ano)
  }
  if (length(filtros$ufs) > 0L) {
    ufs <- as.character(filtros$ufs)
    q <- dplyr::filter(q, .data$estado %in% !!ufs)
  }
  if (length(filtros$medicamentos) > 0L) {
    meds <- as.character(filtros$medicamentos)
    q <- dplyr::filter(q, .data$medicamento %in% !!meds)
  }
  if (length(filtros$catmat) > 0L) {
    catmat <- filtros$catmat
    q <- dplyr::filter(q, .data$catmat %in% !!catmat)
  }
  if (isTRUE(filtros$fornecedor_valido)) {
    q <- dplyr::filter(q, !is.na(.data$fornecedor), .data$fornecedor != "")
  }
  q
}

# Coleta uma query com tratamento de erro: em falha, loga, notifica o usuario
# e devolve um fallback vazio.
safe_collect <- function(query, fallback = data.frame()) {
  tryCatch(
    as.data.frame(dplyr::collect(query)),
    error = function(e) {
      logger::log_error(paste("Falha na query DuckDB:", conditionMessage(e)))
      shiny::showNotification(
        "Nao foi possivel carregar os dados. Ajuste os filtros e tente novamente.",
        type = "error"
      )
      fallback
    }
  )
}

# Chave de cache estavel a partir de um conjunto de filtros (para bindCache).
filtros_cache_key <- function(...) {
  args <- list(...)
  lapply(args, function(x) {
    if (is.null(x)) {
      NULL
    } else if (is.character(x) || is.factor(x)) {
      sort(as.character(x))
    } else {
      x
    }
  })
}

# ---------------------------------------------------------------------------
# Formatadores JS pt-BR para tooltips/eixos do echarts4r.
# ---------------------------------------------------------------------------
js_fmt_brl <- function() {
  htmlwidgets::JS(
    "function(v){",
    "  var x = (v && v.value !== undefined) ? v.value : v;",
    "  if (x == null || isNaN(x)) return '';",
    "  return 'R$ ' + Number(x).toLocaleString('pt-BR', {maximumFractionDigits: 0});",
    "}"
  )
}

js_fmt_brl_axis <- function() {
  htmlwidgets::JS(
    "function(v){",
    "  if (v == null || isNaN(v)) return '';",
    "  return 'R$ ' + Number(v).toLocaleString('pt-BR', {maximumFractionDigits: 0});",
    "}"
  )
}

js_fmt_number <- function() {
  htmlwidgets::JS(
    "function(v){",
    "  var x = (v && v.value !== undefined) ? v.value : v;",
    "  if (x == null || isNaN(x)) return '';",
    "  return Number(x).toLocaleString('pt-BR', {maximumFractionDigits: 0});",
    "}"
  )
}

js_fmt_pct <- function() {
  htmlwidgets::JS(
    "function(v){",
    "  var x = (v && v.value !== undefined) ? v.value : v;",
    "  if (x == null || isNaN(x)) return '';",
    "  var o = {minimumFractionDigits: 1, maximumFractionDigits: 1};",
    "  return Number(x).toLocaleString('pt-BR', o) + '%';",
    "}"
  )
}

# Formata uma proporcao (0..1) como percentual inteiro nos eixos.
js_fmt_pct_prop <- function() {
  htmlwidgets::JS(
    "function(v){if(v==null||isNaN(v))return '';return Math.round(Number(v)*100) + '%';}"
  )
}

# ---------------------------------------------------------------------------
# Colunas de tabela (reactable) em pt-BR. Sao o equivalente dos formatadores JS
# acima para as tabelas — evitam repetir o mesmo colFormat em cada modulo.
# ---------------------------------------------------------------------------

# Coluna monetaria: "R$ 1.234,56".
col_brl <- function(name, digits = 2L, ...) {
  reactable::colDef(
    name = name,
    format = reactable::colFormat(
      prefix = "R$ ", separators = TRUE, digits = digits, locales = "pt-BR"
    ),
    ...
  )
}

# Coluna numerica com separador de milhar. `digits = NULL` mantem as casas
# decimais originais do dado.
col_num <- function(name, digits = NULL, ...) {
  reactable::colDef(
    name = name,
    format = reactable::colFormat(
      separators = TRUE, digits = digits, locales = "pt-BR"
    ),
    ...
  )
}

# ---------------------------------------------------------------------------
# Mapa coropletico do Brasil por UF via echarts4r. `df` deve ter as colunas
# `estado` (sigla da UF, casa com a propriedade `name` do GeoJSON) e `valor`.
# Devolve um objeto echarts4r ja com o mapa registrado, ou NULL se nao houver
# GeoJSON disponivel.
echarts_mapa_uf <- function(df, geojson, valor_label = "Valor",
                            formatter = js_fmt_brl(), cor_baixa = PALETTE$bg_soft,
                            cor_alta = PALETTE$primary) {
  if (is.null(geojson) || nrow(df) == 0L) {
    return(NULL)
  }
  chart <- echarts4r::e_charts(df, estado)
  chart <- echarts4r::e_map_register("BR", geojson)
  chart <- echarts4r::e_map_(chart, "valor", map = "BR", name = valor_label)
  chart <- echarts4r::e_visual_map_(
    chart, "valor",
    inRange = list(color = c(cor_baixa, cor_alta)),
    formatter = formatter
  )
  chart <- echarts4r::e_tooltip(chart, formatter = formatter)
  chart
}
