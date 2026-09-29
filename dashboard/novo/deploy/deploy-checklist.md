# Checklist de deploy

Passo a passo para publicar o Painel CEAF 1B no ambiente da COEST.

> Nome canônico de produção: **`ceaf_1b`**. O diretório de deploy e o subpath da
> URL usam esse nome. **Confirmar com a TI antes de solicitar a regra nginx.**

## Pré-requisitos

- Acesso ao servidor (Amazon Linux 2023, EC2 `c5a.8xlarge`).
- R 4.3.2 em `/usr/bin/Rscript`.
- Shiny Server 1.5.22.1017 ativo (porta 3838, `run_as shiny`).

## Passos

1. **Clonar/copiar o repositório** em `/srv/shiny-server/ceaf_1b/`:

   ```bash
   sudo -u shiny git clone <repo> /srv/shiny-server/ceaf_1b
   cd /srv/shiny-server/ceaf_1b
   ```

2. **Restaurar dependências** como usuário `shiny`:

   ```bash
   sudo -u shiny Rscript -e 'renv::restore()'
   ```

3. **Completar o lockfile** (obrigatório — ver "Pendência" abaixo):

   ```bash
   sudo -u shiny Rscript -e 'renv::install(c("prophet", "writexl")); renv::snapshot()'
   ```

   > **Pendência conhecida:** o `renv.lock` foi herdado do template e **não contém
   > `prophet` nem `writexl`**. Sem este passo, as abas **Previsão de Gastos** e a
   > exportação em `.xlsx` quebram. `prophet` compila via `rstan` — reserve tempo
   > na primeira instalação.
   >
   > **Não instalar `sf`.** Exige GDAL/GEOS/PROJ, indisponíveis no servidor. O app
   > não precisa dele: o GeoJSON do mapa é versionado (passo 4).

4. **Conferir os dados.** O app precisa de três arquivos em `inst/data/`:

   | Arquivo | Como obter |
   |---|---|
   | `br_uf.geojson` | Já vem versionado no repositório. |
   | `compras.parquet` | Gerado no passo 5. |
   | `repasses.parquet` | Gerado no passo 5. |

5. **Gerar os parquets** a partir dos CSV de origem:

   ```bash
   sudo -u shiny CEAF_SOURCE_DIR=/caminho/para/os/csv Rscript data-raw/prepare_data.R
   ```

   O script converte `base_completa.csv` e `repasses.csv` em parquet. Ele também
   tentaria regerar o GeoJSON, mas **apenas se `sf` estiver disponível** — sem `sf`
   ele apenas emite um aviso e mantém o GeoJSON versionado. Esse é o comportamento
   esperado no servidor.

   Alternativa: colocar os parquets já prontos em
   `/mnt/data/dashboards_data/ceaf_1b/` e apontar `DASHBOARDS_DATA_DIR` — o app
   prefere esse caminho quando ele existe.

6. **Verificar permissões** do diretório (deve pertencer a `shiny`):

   ```bash
   sudo chown -R shiny:shiny /srv/shiny-server/ceaf_1b
   ```

7. **Criar o diretório de logs:**

   ```bash
   sudo mkdir -p /mnt/data/shiny-logs/ceaf_1b
   sudo chown shiny:shiny /mnt/data/shiny-logs/ceaf_1b
   ```

8. **Reiniciar o Shiny Server:**

   ```bash
   sudo systemctl restart shiny-server
   ```

9. **Solicitar à TI** a regra nginx (ver `deploy/nginx-config.md`).

10. **Validar o acesso:**

    ```bash
    curl -I https://10.60.154.150/centraldepaineis/ceaf_1b/
    ```

11. **Adicionar o card na Central de Dashboards:** colar o conteúdo de
    `inst/snippets/card_central_ceaf.html` dentro de `<div class="grid" id="grid">`
    em `central_interna.html`.

12. **Verificar os logs** em `/mnt/data/shiny-logs/ceaf_1b/`.

## Validação funcional (pós-deploy)

- [ ] As 8 abas abrem e os KPIs preenchem.
- [ ] O filtro "Fonte de Dados" alterna entre LAI, PNCP e BPS.
- [ ] O mapa coroplético da aba **Gastos Estaduais** renderiza (depende do GeoJSON).
- [ ] A aba **Previsão de Gastos** gera a projeção (depende do `prophet`).
- [ ] O botão de exportação `.xlsx` baixa o arquivo (depende do `writexl`).

## Rollback

O painel é stateless (lê parquets read-only). Para reverter, restaure a versão
anterior do diretório `/srv/shiny-server/ceaf_1b/` e reinicie o Shiny Server.
Nenhuma migração de dados é necessária.
