# Estatisticas puras: preco medio ponderado, ABC (Pareto), concentracao de
# mercado (Gini/Lorenz/CR/IHH) e economia potencial por benchmark.

test_that("weighted_price divide gasto total por quantidade total", {
  # 2 compras: 100 unid a R$ 10 (1000) e 100 unid a R$ 20 (2000) -> R$ 15/unid.
  expect_equal(weighted_price(c(1000, 2000), c(100, 100)), 15)
  # Pondera pela quantidade, nao pela media simples dos precos unitarios.
  expect_equal(weighted_price(c(1000, 200), c(100, 100)), 6)
  expect_true(is.na(weighted_price(numeric(0), numeric(0))))
  expect_true(is.na(weighted_price(100, 0)))
})

test_that("calculate_gini vai de 0 (igualdade) a ~1 (concentracao)", {
  expect_equal(calculate_gini(rep(100, 10)), 0, tolerance = 1e-8)
  expect_gt(calculate_gini(c(1000, 1, 1, 1, 1)), 0.7)
  expect_true(is.na(calculate_gini(numeric(0))))
  expect_true(is.na(calculate_gini(c(0, 0, 0))))
})

test_that("lorenz_points devolve curva monotona iniciando na origem", {
  pts <- lorenz_points(c(10, 20, 30, 40))
  expect_true(all(c("p", "L") %in% names(pts)))
  expect_equal(pts$p[1], 0)
  expect_equal(pts$L[1], 0)
  expect_equal(utils::tail(pts$L, 1), 1)
  expect_false(is.unsorted(pts$L))
})

test_that("market_concentration calcula CR4, CR8 e IHH", {
  # Monopolio: um unico agente detem 100% do mercado.
  mono <- market_concentration(c(100))
  expect_equal(mono$cr4, 1)
  expect_equal(mono$ihh_1, 1)
  expect_equal(mono$ihh_10000, 10000)
  expect_equal(mono$n, 1L)

  # 10 agentes iguais: CR4 = 40%, IHH = 1.000 (mercado desconcentrado).
  igual <- market_concentration(rep(50, 10))
  expect_equal(igual$cr4, 0.4)
  expect_equal(igual$cr8, 0.8)
  expect_equal(igual$ihh_10000, 1000)

  vazio <- market_concentration(numeric(0))
  expect_true(is.na(vazio$cr4))
  expect_equal(vazio$n, 0L)
})

test_that("classificar_abc ordena por valor decrescente e acumula", {
  df <- data.frame(
    item = c("c", "a", "b"),
    valor = c(10, 800, 150),
    stringsAsFactors = FALSE
  )
  out <- classificar_abc(df)

  expect_equal(out$item, c("a", "b", "c"))
  expect_equal(out$acumulado, c(800, 950, 960))
  expect_equal(out$perc_acumulado[3], 1)
  expect_true(all(levels(out$classe) == c("A", "B", "C")))
})

test_that("classificar_abc aplica a regra do painel legado no acumulado", {
  # Caso limite: o maior item sozinho ja passa de 80% do total (83,3%).
  # A regra e a mesma do painel legado (perc_acumulado <= 0,80 -> A), entao o
  # acumulado do 1o item cai na faixa B e nenhum item e classe A. Comportamento
  # intencional para manter paridade com o dashboard_ceaf original.
  out <- classificar_abc(data.frame(valor = c(800, 150, 10)))
  expect_equal(as.character(out$classe), c("B", "C", "C"))
})

test_that("classificar_abc separa A, B e C numa cauda longa", {
  # 80% em 2 itens grandes, o resto pulverizado.
  df <- data.frame(valor = c(500, 300, 120, 50, 30), stringsAsFactors = FALSE)
  out <- classificar_abc(df)
  expect_equal(as.character(out$classe), c("A", "A", "B", "C", "C"))
})

test_that("economia_benchmark usa o menor preco medio como referencia", {
  df <- data.frame(
    estado = c("AA", "BB", "CC"),
    qtd_total = c(100, 100, 100),
    gasto_real = c(2000, 1000, 1500),
    preco_medio = c(20, 10, 15),
    stringsAsFactors = FALSE
  )
  res <- economia_benchmark(df)

  expect_equal(res$preco_ref, 10)
  expect_equal(res$ref$estado, "BB")

  # Ordenado por economia potencial decrescente: AA (1000), CC (500), BB (0).
  expect_equal(res$tabela$estado, c("AA", "CC", "BB"))
  expect_equal(res$tabela$economia_potencial, c(1000, 500, 0))
  expect_equal(res$tabela$gasto_otimizado, c(1000, 1000, 1000))

  # A economia nunca e negativa (o proprio benchmark tem economia zero).
  expect_true(all(res$tabela$economia_potencial >= 0))
})

test_that("economia_benchmark devolve NULL sem precos validos", {
  df <- data.frame(
    estado = "AA", qtd_total = 10, gasto_real = 0, preco_medio = NA_real_,
    stringsAsFactors = FALSE
  )
  expect_null(economia_benchmark(df))
})
