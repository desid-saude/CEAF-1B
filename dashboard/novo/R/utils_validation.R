# utils_validation.R — validacao/saneamento de inputs dos filtros.
# Sempre conversao explicita de tipos; nunca conversao implicita.

# Mantem apenas valores presentes num conjunto permitido. Vetor vazio/NULL
# representa "todos": retorna character(0).
validate_multiselect <- function(values, allowed) {
  if (is.null(values) || length(values) == 0L) {
    return(character(0))
  }
  values <- as.character(values)
  intersect(values, as.character(allowed))
}

# Garante que a fonte de dados selecionada e uma das permitidas; senao usa o
# padrao (BASE_PADRAO).
validate_base <- function(value, allowed = BASES, default = BASE_PADRAO) {
  if (is.null(value) || length(value) != 1L || is.na(value) || !value %in% allowed) {
    return(default)
  }
  as.character(value)
}

# Normaliza um intervalo de datas (dateRangeInput). Devolve c(inicio, fim) como
# Date, invertendo se necessario. NULL/invalido devolve o intervalo cheio.
validate_date_range <- function(range, limites) {
  if (is.null(range) || length(range) != 2L || any(is.na(range))) {
    return(c(limites$min, limites$max))
  }
  lo <- as.Date(range[1])
  hi <- as.Date(range[2])
  c(min(lo, hi), max(lo, hi))
}

# Normaliza um filtro de "Ano" que aceita "Todos" ou um inteiro. Retorna NA_integer_
# para "Todos" (sem filtro) ou o ano como inteiro.
validate_ano <- function(value) {
  if (is.null(value) || length(value) == 0L || is.na(value) || value == "Todos") {
    return(NA_integer_)
  }
  suppressWarnings(as.integer(value))
}

# Escolhe uma selecao valida de uma lista de opcoes, preservando a atual se
# ainda for valida; caso contrario, devolve o primeiro elemento (ou NULL).
selecao_valida <- function(atual, opcoes) {
  if (!is.null(atual) && length(atual) == 1L && atual %in% opcoes) {
    return(atual)
  }
  if (length(opcoes) > 0L) opcoes[1] else NULL
}
