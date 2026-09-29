# utils_stats.R — calculos estatisticos puros e testaveis:
# preco medio ponderado, classificacao ABC (Pareto), concentracao de mercado
# (Lorenz, Gini, CR4/CR8/IHH) e beneficio potencial (benchmark de menor preco).
# Usa o pacote consagrado `ineq` para Gini/Lorenz, nao implementacao propria.

# Preco medio ponderado: total gasto / quantidade total. Retorna NA quando a
# quantidade total e zero ou nao ha dados.
weighted_price <- function(valor, quantidade) {
  valor <- as.numeric(valor)
  quantidade <- as.numeric(quantidade)
  ok <- !is.na(valor) & !is.na(quantidade)
  q <- sum(quantidade[ok])
  if (q == 0) {
    return(NA_real_)
  }
  sum(valor[ok]) / q
}

# Coeficiente de Gini de um vetor de valores nao negativos.
# Distribuicao perfeitamente igual -> 0; concentrada em um so -> proximo de 1.
# Retorna NA quando nao ha dados validos ou a soma e zero.
calculate_gini <- function(x) {
  x <- as.numeric(x)
  x <- x[!is.na(x)]
  if (length(x) == 0L || sum(x) == 0) {
    return(NA_real_)
  }
  as.numeric(ineq::ineq(x, type = "Gini"))
}

# Pontos da curva de Lorenz para plotagem (p = proporcao acumulada de agentes,
# L = proporcao acumulada do valor). Inclui a origem (0, 0).
lorenz_points <- function(x) {
  x <- as.numeric(x)
  x <- x[!is.na(x)]
  if (length(x) == 0L || sum(x) == 0) {
    return(data.frame(p = c(0, 1), L = c(0, 1)))
  }
  lc <- ineq::Lc(x)
  data.frame(p = as.numeric(lc$p), L = as.numeric(lc$L))
}

# Indicadores de concentracao de mercado a partir de um vetor de valores por
# agente (ex.: valor total por fornecedor). Devolve lista com:
#   cr4, cr8 (participacao acumulada dos 4/8 maiores, em proporcao 0..1),
#   ihh_1 (0..1) e ihh_10000 (0..10.000), e n (numero de agentes).
market_concentration <- function(x) {
  x <- as.numeric(x)
  x <- x[!is.na(x) & x > 0]
  total <- sum(x)
  if (length(x) == 0L || total == 0) {
    return(list(cr4 = NA_real_, cr8 = NA_real_, ihh_1 = NA_real_, ihh_10000 = NA_real_, n = 0L))
  }
  shares <- sort(x / total, decreasing = TRUE)
  list(
    cr4 = sum(utils::head(shares, 4)),
    cr8 = sum(utils::head(shares, 8)),
    ihh_1 = sum(shares^2),
    ihh_10000 = sum((100 * shares)^2),
    n = length(shares)
  )
}

# Classificacao ABC (Pareto) de itens por valor. Recebe um data.frame com uma
# coluna de valor (`valor_col`) e devolve o mesmo data.frame ordenado por valor
# decrescente, com colunas adicionais: acumulado, perc_acumulado e classe (A/B/C).
classificar_abc <- function(df, valor_col = "valor",
                            limite_a = ABC_LIMITE_A, limite_b = ABC_LIMITE_B) {
  v <- as.numeric(df[[valor_col]])
  ord <- order(v, decreasing = TRUE)
  df <- df[ord, , drop = FALSE]
  v <- v[ord]
  total <- sum(v, na.rm = TRUE)
  acumulado <- cumsum(v)
  perc <- if (total > 0) acumulado / total else rep(NA_real_, length(v))
  classe <- ifelse(
    perc <= limite_a, "A",
    ifelse(perc <= limite_b, "B", "C")
  )
  df$valor <- v
  df$acumulado <- acumulado
  df$perc_acumulado <- perc
  df$classe <- factor(classe, levels = c("A", "B", "C"))
  rownames(df) <- NULL
  df
}

# Beneficio (economia) potencial por agente em relacao ao menor preco medio
# observado (benchmark). Recebe data.frame com colunas de quantidade, valor e
# preco medio por agente; devolve lista com a tabela (economia por agente) e o
# benchmark (preco de referencia e agente de referencia).
# `df` deve conter: <grupo>, qtd_total, gasto_real, preco_medio.
economia_benchmark <- function(df) {
  df <- df[!is.na(df$preco_medio) & df$preco_medio > 0, , drop = FALSE]
  if (nrow(df) == 0L) {
    return(NULL)
  }
  idx_ref <- which.min(df$preco_medio)
  preco_ref <- df$preco_medio[idx_ref]
  ref_row <- df[idx_ref, , drop = FALSE] # capturado antes de reordenar
  df$preco_referencia <- preco_ref
  df$gasto_otimizado <- df$qtd_total * preco_ref
  df$economia_potencial <- pmax(0, df$gasto_real - df$gasto_otimizado)
  df <- df[order(df$economia_potencial, decreasing = TRUE), , drop = FALSE]
  rownames(df) <- NULL
  list(
    tabela = df,
    preco_ref = preco_ref,
    ref = ref_row
  )
}
