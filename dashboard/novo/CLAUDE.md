# CLAUDE.md — Instruções para Claude Code

## O que é este projeto

Painel **Shiny/R** de monitoramento das aquisições do **CEAF 1B** (Componente
Especializado da Assistência Farmacêutica, Grupo 1B), publicado no **Painel DESID**
(COEST/DESID, Ministério da Saúde).

É a **migração do painel legado** `dashboard_ceaf/` (Shiny + DT + plotly + ggplot2,
CSV em memória) para o **template padrão do Painel DESID** (`template shiny/`).
Ao contrário do template, este painel usa **dados reais**.

Nome canônico de produção: **`ceaf_1b`** — diretório de deploy
(`/srv/shiny-server/ceaf_1b/`) e subpath da URL (`/centraldepaineis/ceaf_1b/`).

## Regras invioláveis

- Usar `pacote::função`, **nunca** `library()` em `R/` (exceção: `globals.R`).
- Usar `bindCache()` em reactives caras (queries).
- Usar `bindEvent()`/`observeEvent()` em observers — nunca `observe({ input$x; ... })`.
- Usar `req()` para validar inputs no início de reactives/observers.
- Sanear todo input de filtro por `utils_validation.R` antes de entrar na query.
- Formatar números em pt-BR via `utils_format.R` (`format_brl`, `format_number_br`,
  `format_percent_br`, `format_date_br`).
- Buscar cores em `globals.R` (`PALETTE`, `CHART_SERIES_COLORS`, `ABC_COLORS`,
  `FORECAST_COLORS`), **nunca** hardcodar hex em módulos.
- Construir HTML com `htmltools::tags`/`tagList`, nunca `paste0()`.
- Respeitar limites do ambiente (DuckDB threads/memory conservadores via env var).

## O que NUNCA fazer

- Adicionar `shinydashboard`, `DT`, `plotly`/`ggplotly`, `data.table`,
  `RPostgres`/`RPostgreSQL`/`pool` (tudo isso existia no painel legado e foi
  removido de propósito).
- **Somar bases diferentes** (LAI, PNCP, BPS não são comparáveis entre si).
- Ler arquivo dentro de `reactive`/`renderXxx` sem cache.
- Instalar `sf` no servidor de produção (não há GDAL/GEOS/PROJ). O GeoJSON é
  versionado justamente para isso — ver `ARCHITECTURE.md`.
- Usar `paste0()` para construir HTML.
- Quebrar a estrutura de pastas.
- Mudar a paleta sem editar `globals.R` **e** `inst/www/css/custom.scss`.
- Adicionar dependências sem registrar no `renv` (`renv::snapshot()`).

## Comandos úteis

- Rodar app em dev: `shiny::runApp()`
- Preparar os dados (parquet + GeoJSON): `Rscript data-raw/prepare_data.R`
- Rodar testes: `testthat::test_dir("tests/testthat")`
- Lintar: `lintr::lint_dir("R")`
- Formatar: `styler::style_dir("R")`
- Restaurar dependências: `renv::restore()`
- Adicionar dependência: `renv::install("pacote")` e depois `renv::snapshot()`
- Rodar sem o renv do projeto (dev local): prefixar com
  `RENV_CONFIG_AUTOLOADER_ENABLED=FALSE`

## Onde modificar para...

- **Mudar paleta/cor institucional:** `R/globals.R` (`PALETTE`) +
  `inst/www/css/custom.scss`.
- **Adicionar uma aba:** criar `R/mod_<nome>.R` (`mod_<nome>_ui(id, meta)` /
  `mod_<nome>_server(id, con, meta)`), registrar em `R/ui.R` (`nav_panel`) e
  `R/server.R`.
- **Adicionar um KPI:** `ui_kpi_card()` de `R/ui_components.R`.
- **Mudar a origem dos dados:** `data-raw/prepare_data.R` (ETL) e
  `compras_parquet_path()`/`repasses_parquet_path()` em `globals.R`.
- **Adicionar um filtro à query:** `build_query_compras()` em `server_helpers.R`
  + um validador em `utils_validation.R`.
- **Mudar Notas Técnicas ou Sobre:** editar `inst/content/*.md`.

## Arquitetura em uma tela

```
app.R          carrega R/ (globals primeiro), abre 1 conexão DuckDB por processo,
               monta `meta` (lookups de filtros + geojson) e sobe o shinyApp
R/globals.R    paleta, constantes, paths, limites do DuckDB  (única fonte de cor)
R/ui.R         page_navbar: 4 nav_menu -> 8 abas + Notas Técnicas + Sobre
R/server.R     registra os 10 módulos, passando (con, meta)
R/mod_*.R      1 módulo por aba, com filtros próprios (não há sidebar global)
R/utils_data.R DuckDB: views read-only sobre parquet + lookups
R/server_helpers.R  build_query_compras() (dbplyr lazy) + safe_collect() + fmt JS
R/utils_stats.R     funções puras: ABC, Gini/Lorenz, CR4/CR8/IHH, benchmark
```

## Paridade com o painel legado (não regredir)

Ao mexer nestes pontos, manter o comportamento do `dashboard_ceaf/`:

- Regra ABC: `perc_acumulado <= 0,80 -> A` (`server.R:501` do legado). O caso em
  que o maior item sozinho passa de 80% e cai em "B" é **intencional**; há teste
  documentando.
- Linhas sem data são descartadas na carga (`server.R:97` do legado).
- Preço médio é **ponderado** por quantidade, não média simples.

## Critério de cor por família

| Família | Classe CSS card | Cor |
|---|---|---|
| Financiamento e Recursos | `fam-financiamento` | Azul SUS `#005BAB` |
| Produção e Assistência | `fam-producao` | Azul Pantone 662 `#302681` |
| Investimentos e Capital | `fam-investimentos` | Verde SUS `#009440` |
| Acesso e Cobertura | `fam-acesso` | Cinza `#575756` |

CEAF 1B = **Produção e Assistência** = Azul Pantone 662 `#302681`.

## Cenário técnico do ambiente

- Amazon Linux 2023 em AWS EC2 `c5a.8xlarge` (32 vCPU, 62 GiB RAM, **sem swap**).
- R 4.3.2 (piso). Shiny Server 1.5.22.1017 na porta 3838.
- Multi-tenant (compartilhado com RStudio, ETL/Airbyte). Ser conservador com CPU e
  RAM (DuckDB threads=4, memory=8GB por padrão).
- Reverse proxy via container `desid-nginx` para URLs na intranet.
- **Sem GDAL/GEOS/PROJ** → sem `sf`, sem `leaflet` em produção.

## Avisos críticos

- Não rodar dois processos sobre o mesmo parquet em modo write (lock DuckDB).
- Timeout da sessão é **900s (15 min)**, sobrescrevendo o padrão global do
  servidor (`app_idle_timeout 0`) via `.shiny-server-config`.
- `renv.lock` foi herdado do template e **não tem `prophet` nem `writexl`**:
  instalar e `renv::snapshot()` no servidor (ver `deploy/deploy-checklist.md`).
- Não fazer ajustes que dependam de bibliotecas de sistema (`dnf`) sem alinhar
  com a Assessoria de TI.
