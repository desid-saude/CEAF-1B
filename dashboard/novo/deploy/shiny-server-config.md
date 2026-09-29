# Configuração do Shiny Server para este painel

Este painel roda sob o **Shiny Server Open Source 1.5.22.1017** (porta 3838,
`run_as shiny`, `site_dir=/srv/shiny-server`).

## Arquivo `.shiny-server-config` (na raiz do painel)

O painel inclui um arquivo `.shiny-server-config` na raiz:

```
app_idle_timeout 900;
app_init_timeout 60;
simple_scheduler 20;
```

### Por que existe

A configuração **global** do servidor está com `app_idle_timeout 0` (sessões nunca
expiram). Isso é ruim num ambiente multi-tenant sem swap: sessões abandonadas
seguram processos R e memória indefinidamente.

Este arquivo **sobrescreve** o comportamento apenas para este painel:

- `app_idle_timeout 900` — encerra a sessão após **15 min** de inatividade.
- `app_init_timeout 60` — tempo máximo de inicialização do processo.
- `simple_scheduler 20` — limite de processos simultâneos para o app.

> `app_init_timeout 60` é suficiente porque a inicialização do app (abrir o DuckDB
> e carregar os lookups) é rápida. O custo do Prophet é **por requisição**, não na
> inicialização — quem cobre isso é o `proxy_read_timeout` do nginx.

### Como o Shiny Server aplica

Coloque o painel em `/srv/shiny-server/ceaf_1b/`. O Shiny Server aplica
automaticamente as diretivas locais quando o `.shiny-server-config` está presente
na raiz da aplicação (não é necessário editar `/etc/shiny-server/shiny-server.conf`).

Se a versão/instalação do Shiny Server em uso **não** suportar override local,
aplique as mesmas diretivas em um bloco `location /ceaf_1b { ... }` dentro de
`/etc/shiny-server/shiny-server.conf` e recarregue:

```bash
sudo systemctl restart shiny-server
```

## Variáveis de ambiente relevantes

Definíveis no ambiente do serviço (ou em `/etc/shiny-server/`):

| Variável | Padrão | Efeito |
|---|---|---|
| `DUCKDB_THREADS` | `4` | Threads do DuckDB (conservador; multi-tenant) |
| `DUCKDB_MEMORY` | `8GB` | Limite de memória do DuckDB |
| `DASHBOARDS_DATA_DIR` | `/mnt/data/dashboards_data/` | Diretório dos parquets de produção (`<dir>/ceaf_1b/`) |
| `APP_CACHE_LIMIT_MB` | `500` | Limite do cache reativo em disco |
| `CEAF_SOURCE_DIR` | — | Só para `data-raw/prepare_data.R`: pasta com os CSV de origem |

Quando `DASHBOARDS_DATA_DIR/ceaf_1b/compras.parquet` existe, o app o prefere; caso
contrário, cai para `inst/data/compras.parquet`.

## Logs

Os logs da aplicação são gravados em `/mnt/data/shiny-logs/ceaf_1b/` (não em
`/var/log`, pois o disco raiz está saturado). Se o diretório não existir ou não for
gravável, o app cai para `tempdir()` automaticamente.

Crie o diretório de logs antes do deploy:

```bash
sudo mkdir -p /mnt/data/shiny-logs/ceaf_1b
sudo chown shiny:shiny /mnt/data/shiny-logs/ceaf_1b
```
