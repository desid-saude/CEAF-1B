# dependencies.R — NAO e codigo executavel do app.
# Existe apenas para o renv detectar todas as dependencias declaradas do painel,
# inclusive as usadas so em data-raw/ (arrow, sf) e no ferramental de dev
# (testthat, lintr, styler), garantindo que entrem no renv.lock via
# renv::snapshot(). O bloco nunca executa.

if (FALSE) {
  # UI / app
  library(shiny)
  library(bslib)
  library(shinyWidgets)
  library(shinyjs)
  library(htmltools)
  library(htmlwidgets)
  library(sass)
  library(markdown)

  # Visualizacao e tabelas
  library(echarts4r)
  library(reactable)

  # Camada de dados
  library(duckdb)
  library(DBI)
  library(dbplyr)
  library(dplyr)
  library(arrow) # data-raw/prepare_data.R (CSV -> parquet)
  library(lubridate)
  library(jsonlite) # leitura do GeoJSON das UFs

  # Estatistica e modelagem
  library(ineq) # Gini / curva de Lorenz (concentracao de mercado)
  library(prophet) # previsao de gastos (aba Previsao)

  # Exportacao
  library(writexl) # download das tabelas em .xlsx

  # Observabilidade
  library(logger)

  # data-raw apenas: conversao da malha de UFs (RDS -> GeoJSON).
  # NAO instalar no servidor de producao — exige GDAL/GEOS/PROJ, indisponiveis
  # (mesma restricao que barra o leaflet no template). O GeoJSON gerado por este
  # pacote e versionado em inst/data/, entao o app em producao nao precisa de sf.
  library(sf)

  # Dev / qualidade
  library(testthat)
  library(withr)
  library(lintr)
  library(styler)
}
