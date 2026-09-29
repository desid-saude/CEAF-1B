# Changelog

Todas as mudanças relevantes deste projeto são documentadas neste arquivo.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt-BR/1.0.0/) e o
versionamento segue [SemVer](https://semver.org/lang/pt-BR/).

## [3.0.0] - 2026-07-14

Migração do painel legado (`dashboard_ceaf/`, v2.0) para o **template padrão do
Painel DESID**. Reescrita da camada de apresentação e de dados, preservando
indicadores, cálculos e recortes.

### Added
- Estrutura modular do template: `app.R` + `R/` (globals, theme, ui, server,
  8 módulos de aba, utils) + `inst/` + `tests/` + `deploy/`.
- Camada de dados DuckDB: views read-only sobre parquet, queries lazy (dbplyr),
  limites conservadores de threads/memória por env var, conexão única por processo.
- `data-raw/prepare_data.R`: converte as bases do painel legado (CSV + RDS) em
  parquet e GeoJSON.
- Tema `bslib` parametrizado pela paleta do Manual de Defeso Eleitoral 2026.
- Abas obrigatórias **Notas Técnicas** e **Sobre** (markdown em `inst/content/`).
- Cabeçalho e rodapé institucionais, loader inicial e skip-link de acessibilidade.
- Exportação das tabelas em `.xlsx` e `.csv`.
- 125 testes (formatação pt-BR, ABC, Gini/Lorenz, CR/IHH, benchmark, validação de
  filtros e smoke browserless).
- Documentação: README, ARCHITECTURE, CLAUDE, guias de deploy e checklist.
- Snippet do card para a Central de Dashboards.

### Changed
- **Gráficos:** `ggplot2`/`plotly` → `echarts4r`.
- **Tabelas:** `DT` → `reactable`.
- **Dados:** `base_completa.csv` lido em memória a cada sessão → parquet via DuckDB.
- **Mapa:** `sf`/`geobr` em runtime → GeoJSON pré-gerado e versionado, consumido
  por `echarts4r::e_map_register()` (o servidor de produção não tem GDAL/GEOS/PROJ).
- **Cor institucional:** `#001F3F` (fora da paleta oficial) → Azul Pantone 662 C
  `#302681` (família Produção e Assistência).
- **Filtros:** agora saneados por `utils_validation.R` antes de chegar à query.
- **Estatística:** cálculos extraídos para funções puras e testadas em
  `utils_stats.R` (antes, embutidos nos reactives do `server.R`).

### Removed
- `DT`, `plotly`, `ggplot2`, `tidyverse`, `shinycssloaders`, `geobr`, `bsicons`,
  `pacman` (proibidos pelo template ou substituídos).

### Preserved (paridade com o legado — não regredir)
- Estrutura de navegação: 4 grupos e as mesmas 8 abas, com os mesmos nomes.
- Regra da curva ABC (`perc_acumulado <= 0,80 -> A`), incluindo o caso limite em
  que o maior item sozinho ultrapassa 80% e é classificado "B".
- Descarte das linhas sem data na carga (1.350 de 10.094).
- Bases LAI/PNCP/BPS nunca somadas entre si.
- Preço médio ponderado por quantidade.

### Pendências antes do deploy
- **`renv.lock`:** herdado do template (R 4.3.2, PPM rhel9, 121 pacotes). Faltam
  `prophet` e `writexl` — instalar e `renv::snapshot()` **no servidor**. Não foi
  gerado um lock novo em desenvolvimento porque o ambiente local é R 4.6.1
  (Windows) e pinaria versões incompatíveis com o piso R 4.3.2.
- **Nome de produção (`ceaf_1b`)** e a regra nginx do subpath: confirmar com a TI.
- **`APP_UPDATED`** (`globals.R`): conferir a data real da última carga dos dados.
- **Família temática/cor:** confirmar "Produção e Assistência" com a COEST.
- **Marca institucional:** confirmar que os arquivos em `inst/www/img/` são as
  assinaturas oficiais vigentes.
