# Painel de Monitoramento do CEAF 1B

Painel analítico das **aquisições de medicamentos do Componente Especializado da
Assistência Farmacêutica (CEAF), Grupo 1B** — publicado no **Painel DESID**
(Coordenação de Gestão de Dados Estatísticos em Saúde — COEST/DESID, Ministério
da Saúde).

Esta é a **migração do painel legado** (`dashboard_ceaf/`, Shiny + DT + plotly +
ggplot2) para o **template padrão do Painel DESID** (`template shiny/`):
`bslib` + `echarts4r` + `reactable` + DuckDB/parquet, com paleta e tipografia do
Manual de Defeso Eleitoral 2026.

> **Dados reais.** Diferente do template (que usa dados sintéticos), este painel
> lê as bases reais de compras (LAI, PNCP, BPS) e repasses (FNS) do painel
> legado, convertidas para parquet por `data-raw/prepare_data.R`.

## Indicadores

Oito abas, agrupadas em quatro grupos temáticos (`nav_menu`):

| Grupo | Aba | O que mostra |
|---|---|---|
| Análise de Gastos | **Visão Geral** | KPIs, top 5 medicamentos, séries (acumulada, trimestral, mensal, anual) e curva ABC/Pareto paginada |
| Análise de Gastos | **Previsão de Gastos** | Projeção da série mensal por medicamento (Prophet) com intervalo de confiança |
| Análise de Preços | **Evolução e Distribuição** | Preço médio ponderado ao longo do tempo e sua dispersão |
| Análise de Preços | **Economia Potencial** | Economia se todos comprassem ao menor preço observado (benchmark) |
| Análise de Fornecedores | **Perfil** | Composição e participação dos fornecedores |
| Análise de Fornecedores | **Concentração de Mercado** | Lorenz/Gini, CR4, CR8 e IHH |
| Comparativo entre Estados | **Gastos Estaduais** | Mapa coroplético e ranking por UF (inclui per capita) |
| Comparativo entre Estados | **Repasses Federais** | Repasses do FNS por UF/medicamento frente ao gasto observado |

Mais as abas obrigatórias **Notas Técnicas** e **Sobre**.

Cada aba tem **filtros próprios** (fonte de dados, período, UF, medicamento), porque
são recortes analíticos distintos — não há sidebar global como no template.

> As três bases de compras (**LAI**, **PNCP**, **BPS**) **não são comparáveis entre si**
> e nunca são somadas: o filtro "Fonte de Dados" seleciona uma por vez.

## Stack

`shiny` + `bslib` (Bootstrap 5), `echarts4r` (gráficos e mapas), `reactable`
(tabelas), `DuckDB` + `arrow`/parquet (dados), `ineq` (Gini/Lorenz), `prophet`
(previsão), `writexl` (exportação).

Cor institucional: **Azul Pantone 662 C `#302681`** — família temática
**Produção e Assistência** (ver `ARCHITECTURE.md`).

## Pré-requisitos

- **R >= 4.3.2** (piso do servidor de produção).
- Para rodar `data-raw/prepare_data.R`: pacote `sf` (exige GDAL/GEOS/PROJ).
  Só é necessário **em desenvolvimento** — ver "Dados" abaixo.

## Instalação

```r
renv::restore()
```

> **Pendência conhecida:** o `renv.lock` foi herdado do template (R 4.3.2,
> PPM rhel9, 121 pacotes) e **ainda não contém `prophet` e `writexl`**, que este
> painel adiciona. Após o `restore()`, rode no servidor:
>
> ```r
> renv::install(c("prophet", "writexl"))
> renv::snapshot()
> ```
>
> `prophet` compila via `rstan` — reserve tempo na primeira instalação.
> **Não** instalar `sf` no servidor (ver "Dados").

## Dados

O app lê dois parquets e um GeoJSON em `inst/data/`, gerados a partir da pasta
`df/` do painel legado (`dashboard_ceaf/df/`):

```bash
Rscript data-raw/prepare_data.R
```

| Saída | Origem | Versionado? |
|---|---|---|
| `compras.parquet` (8.744 linhas) | `base_completa.csv` | Não — regenerável |
| `repasses.parquet` (8.910 linhas) | `repasses.csv` | Não — regenerável |
| `br_uf.geojson` | `mapa_brasil_leve.rds` | **Sim** |

O GeoJSON **é versionado de propósito**: gerá-lo exige o pacote `sf`
(GDAL/GEOS/PROJ), indisponível no servidor de produção — a mesma restrição que
barra o `leaflet` no template. Assim o deploy não depende dessas bibliotecas de
sistema. Só precisa ser regerado, localmente, se a malha do IBGE mudar.

A base de compras descarta as linhas sem data (1.350 de 10.094), **exatamente como
o painel legado** (`dashboard_ceaf/server.R:97`, `filter(!is.na(Data))`).

Aponte `CEAF_SOURCE_DIR` para outra pasta de origem, se necessário.

## Rodar em desenvolvimento

```r
shiny::runApp()
```

Se o `renv` do projeto ainda não estiver populado e você quiser usar a biblioteca
de pacotes do usuário:

```bash
RENV_CONFIG_AUTOLOADER_ENABLED=FALSE Rscript -e 'shiny::runApp()'
```

## Rodar os testes

```r
testthat::test_dir("tests/testthat")
```

125 testes: formatação pt-BR, estatística (ABC, Gini/Lorenz, CR/IHH, benchmark),
validação de filtros e smoke test browserless (DuckDB abre/consulta/fecha, UI monta,
tema Sass compila).

## Qualidade de código

```r
lintr::lint_dir("R")     # lint
styler::style_dir("R")   # formatação
```

## Estrutura de pastas

```
app.R                 entry point (carrega R/, abre o DuckDB, monta metadados)
R/                    lógica (globals, theme, ui, server, 8 módulos, utils)
inst/www/             assets estáticos (css/js/img)
inst/content/         markdown das abas Notas Técnicas e Sobre
inst/data/            parquets (gerados) e GeoJSON (versionado)
inst/snippets/        card HTML para a Central de Dashboards
data-raw/             prepare_data.R (CSV/RDS -> parquet/GeoJSON)
tests/testthat/       testes
deploy/               guias de deploy (Shiny Server, nginx, checklist)
```

Ver [ARCHITECTURE.md](ARCHITECTURE.md) para o racional das decisões e o que mudou
em relação ao painel legado.

## Deploy

Ver [deploy/deploy-checklist.md](deploy/deploy-checklist.md),
[deploy/shiny-server-config.md](deploy/shiny-server-config.md) e
[deploy/nginx-config.md](deploy/nginx-config.md).

Nome canônico de produção: **`ceaf_1b`** (`/srv/shiny-server/ceaf_1b/`,
`/centraldepaineis/ceaf_1b/`).

## Autoria

Painel legado: Theo da Fonseca Torres e Felipe Duplat Luz (COEST/DESID).
Migração para o template DESID: COEST/DESID.
