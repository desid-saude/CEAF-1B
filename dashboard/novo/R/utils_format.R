# utils_format.R — formatacao pt-BR.
# Separador de milhar ".", decimal ",", moeda "R$ X.XXX,XX", data dd/mm/aaaa.
# Todas as funcoes sao vetorizadas e preservam NA como NA_character_.

# Numero pt-BR com N casas decimais.
format_number_br <- function(x, digits = 0L) {
  x <- as.numeric(x)
  out <- formatC(
    x,
    format = "f",
    digits = as.integer(digits),
    big.mark = ".",
    decimal.mark = ","
  )
  out[is.na(x)] <- NA_character_
  out
}

# Moeda pt-BR: "R$ 1.234,56". Valores muito grandes podem ser abreviados
# (mil/mi/bi) via abbrev = TRUE para uso em KPIs.
format_brl <- function(x, digits = 2L, abbrev = FALSE) {
  x <- as.numeric(x)
  if (isTRUE(abbrev)) {
    return(format_brl_abbrev(x))
  }
  out <- paste0("R$ ", format_number_br(x, digits))
  out[is.na(x)] <- NA_character_
  out
}

# Abreviacao pt-BR de moeda para cabecalhos: R$ 1,2 mi / R$ 3,4 bi.
format_brl_abbrev <- function(x) {
  x <- as.numeric(x)
  abs_x <- abs(x)
  out <- character(length(x))
  bi <- !is.na(x) & abs_x >= 1e9
  mi <- !is.na(x) & abs_x >= 1e6 & abs_x < 1e9
  mil <- !is.na(x) & abs_x >= 1e3 & abs_x < 1e6
  small <- !is.na(x) & abs_x < 1e3
  out[bi] <- paste0("R$ ", format_number_br(x[bi] / 1e9, 1), " bi")
  out[mi] <- paste0("R$ ", format_number_br(x[mi] / 1e6, 1), " mi")
  out[mil] <- paste0("R$ ", format_number_br(x[mil] / 1e3, 1), " mil")
  out[small] <- paste0("R$ ", format_number_br(x[small], 2))
  out[is.na(x)] <- NA_character_
  out
}

# Percentual pt-BR. Espera valor ja em pontos percentuais (ex.: 12.3 -> "12,3%").
format_percent_br <- function(x, digits = 1L) {
  x <- as.numeric(x)
  out <- paste0(format_number_br(x, digits), "%")
  out[is.na(x)] <- NA_character_
  out
}

# Data pt-BR dd/mm/aaaa. Aceita Date ou POSIXct.
format_date_br <- function(x) {
  if (inherits(x, "POSIXt")) {
    x <- as.Date(x)
  } else if (!inherits(x, "Date")) {
    x <- as.Date(x)
  }
  out <- format(x, "%d/%m/%Y")
  out[is.na(x)] <- NA_character_
  out
}

# Mes/ano abreviado pt-BR (ex.: "jul/2026"). Aceita Date.
format_mes_ano_br <- function(x) {
  meses <- c(
    "jan", "fev", "mar", "abr", "mai", "jun",
    "jul", "ago", "set", "out", "nov", "dez"
  )
  x <- as.Date(x)
  out <- paste0(meses[as.integer(format(x, "%m"))], "/", format(x, "%Y"))
  out[is.na(x)] <- NA_character_
  out
}
