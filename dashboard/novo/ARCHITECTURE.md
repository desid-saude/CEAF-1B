# ARCHITECTURE.md — Decisões arquiteturais

Racional das decisões do Painel CEAF 1B e do que mudou na migração do painel
legado (`dashboard_ceaf/`) para o template padrão do Painel DESID. Complementa
`CLAUDE.md` (regras operacionais) e `README.md` (uso).

## De onde viemos: o painel legado

O `dashboard_ceaf/` é um app Shiny de 3.845 linhas em 4 arquivos (`global.R` com
1.191 linhas concentrando UI e helpers, `server.R` com 2.589). Stack: `tidyverse`,
`DT`, `plotly`, `ggplot2`, `shinycssloaders`, `geobr`/`sf`, lendo `base_completa.csv`
inteiro em memória a cada sessão.

Praticamente tudo nessa stack é **proibido** pelo template (`DT`, `plotly`,
`shinydashboard`, `data.table`). A migração é, portanto, uma reescrita da camada
de apresentação e de dados — preservando **indicadores, cálculos e recortes**.

## O que foi preservado (paridade com o legado)

- **Estrutura de navegação idêntica:** 4 grupos (`nav_menu`) e as mesmas 8 abas,
  com os mesmos nomes. Ver a tabela no `README.md`.
- **Regra da curva ABC:** `perc_acumulado <= 0,80 -> A`, `<= 0,95 -> B`, senão `C`
  (`utils_stats.R::classificar_abc`), a mesma de `dashboard_ceaf/server.R:501`.
  Inclui o caso limite em que o maior item sozinho ultrapassa 80% e cai em B —
  comportamento mantido de propósito, com teste que o documenta.
- **Descarte de linhas sem data:** 1.350 de 10.094 linhas, como
  `dashboard_ceaf/server.R:97` (`filter(!is.na(Data))`).
- **Bases não comparáveis:** LAI, PNCP e BPS nunca são somadas; o filtro de fonte
  seleciona uma por vez, como no legado.
- **Preço médio ponderado** (gasto total / quantidade total), não média simples.

## Decisões e racional

### Um módulo por aba, com filtros próprios (não sidebar global)
O template tem uma sidebar de filtros compartilhada porque suas 3 abas olham o
mesmo recorte. Aqui não: cada aba é um recorte analítico distinto (a Previsão
opera sobre um medicamento; a Concentração, sobre um ano; o Comparativo, sobre
UFs). Uma sidebar global obrigaria a filtros irrelevantes em metade das abas.
Cada `mod_*` traz seus próprios controles e seu botão "Aplicar filtros".

### `echarts4r` (não `plotly`/`ggplot2`)
Substitui os ~20 gráficos `ggplot2`/`plotly` do legado. Tooltip/hover nativos,
melhor performance com séries longas e formatação pt-BR via formatadores JS
(`server_helpers.R`). `plotly` é proibido pelo template.

### `reactable` (não `DT`)
Substitui as `DT::datatable` do legado (incluindo a "Base Completa"), sem a
dependência proibida. Exportação em `.xlsx`/`.csv` via `writexl`/`utils::write.csv`.

### DuckDB + parquet (não CSV em memória)
O legado lê `base_completa.csv` inteiro por sessão. Aqui os CSV viram parquet uma
vez (`data-raw/prepare_data.R`) e o DuckDB os expõe como **views read-only**;
as queries são lazy (dbplyr) e só materializam agregados pequenos (`safe_collect`).
Limites conservadores de threads/memória (env var) por ser máquina multi-tenant
sem swap. A conexão é única por processo, aberta em `app.R` e reaproveitada entre
sessões.

### GeoJSON versionado (o servidor não tem GDAL/GEOS/PROJ)
O legado desenha o mapa com `sf`/`geobr` em tempo de execução. O servidor de
produção **não tem** as bibliotecas de sistema GDAL/GEOS/PROJ — a mesma restrição
que mantém o `leaflet` desabilitado no template. Solução: `prepare_data.R` converte
a malha (`mapa_brasil_leve.rds`) em `br_uf.geojson` **em desenvolvimento**, o
arquivo é **versionado**, e o app o consome via `echarts4r::e_map_register()`.
Assim o mapa coroplético funciona em produção sem nenhuma lib de sistema.

### `prophet` mantido
É a única dependência pesada herdada do legado (compila via `rstan`). Não há
substituto no template e a aba de Previsão é um requisito do painel. Fica isolada
em `mod_previsao.R`, com `tryCatch` — falha na modelagem degrada a aba, não o app.

### Azul Pantone 662 C como cor institucional
CEAF 1B é assistência farmacêutica → família **Produção e Assistência**, cuja cor
no Manual de Defeso 2026 é o Azul Pantone 662 C `#302681`. (O legado usava
`#001F3F`, azul-marinho fora da paleta oficial.) A cor é fonte única em
`globals.R` (`PALETTE$primary`) e chega ao CSS por variáveis Sass — trocar a
paleta = editar `globals.R` + `inst/www/css/custom.scss`.

### Cores semânticas fora dos gráficos
`ABC_COLORS` (A/B/C) e `FORECAST_COLORS` (histórico/previsão) vivem em `globals.R`,
não nos módulos — nenhum hex hardcoded em `R/mod_*.R`.

### Estatística via `ineq` (não implementação própria)
Gini e curva de Lorenz saem do pacote consagrado `ineq`. CR4/CR8/IHH e a
classificação ABC são funções puras em `utils_stats.R`, cobertas por testes —
separadas da camada reativa, como no template.

## Suposições feitas (validar com a COEST)

1. **Nome de produção:** assumido `ceaf_1b` (diretório de deploy e subpath da URL).
   Validar com a TI antes de solicitar a regra nginx.
2. **`renv.lock` herdado:** o lock veio do template (R 4.3.2, PPM rhel9, 121
   pacotes) e **não contém `prophet` nem `writexl`**. Precisa de
   `renv::install()` + `renv::snapshot()` no servidor. Não foi gerado um lock novo
   aqui porque este ambiente de desenvolvimento roda R 4.6.1 (Windows) e pinaria
   versões incompatíveis com o piso R 4.3.2 do servidor.
3. **Atualização dos dados:** `APP_UPDATED` está como "jul/2026". Conferir a data
   real da última carga das bases antes de publicar.
4. **Família temática:** assumido **Produção e Assistência** (Azul Pantone 662).
   Se a COEST classificar o CEAF como "Financiamento e Recursos", trocar
   `PALETTE$primary` para o Azul SUS `#005BAB`.
5. **Marca institucional:** `inst/www/img/marca_ms_defeso.png` e `favicon.png`
   vieram do template. Confirmar que são as assinaturas oficiais vigentes.
6. **Repasses:** a base do FNS (`repasses.csv`) tem granularidade anual e não traz
   data; a aba Repasses cruza por ano/UF/medicamento, como no legado.

## Fluxo de dados (resumo)

```
CSV/RDS do painel legado (dashboard_ceaf/df/)
   -> data-raw/prepare_data.R
   -> parquet + GeoJSON (inst/data/)
   -> DuckDB views read-only  ->  dbplyr lazy (build_query_compras)
   -> agregados pequenos (safe_collect)  ->  echarts4r / reactable / KPIs (por módulo)
```
