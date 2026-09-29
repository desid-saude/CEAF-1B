# Configuração nginx para a Assessoria de TI

O painel é publicado atrás do container `desid-nginx` (nginx:1.27-alpine), que
faz reverse proxy da intranet para o Shiny Server (porta 3838).

> **Responsabilidade:** a configuração final do nginx é da Assessoria de TI.
> Este documento fornece o snippet pronto para facilitar a solicitação.

## Regra solicitada

- **Location:** `/centraldepaineis/ceaf_1b/`
- **Proxy pass:** `http://127.0.0.1:3838/ceaf_1b/`

## Snippet (colar na config do `desid-nginx`)

```nginx
location /centraldepaineis/ceaf_1b/ {
    proxy_pass http://127.0.0.1:3838/ceaf_1b/;
    proxy_redirect / /centraldepaineis/ceaf_1b/;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 600;
}
```

O cabeçalho `Upgrade`/`Connection` é obrigatório: o Shiny usa **WebSocket** para a
comunicação reativa. Sem ele, o painel carrega mas não atualiza.

`proxy_read_timeout 600` também importa aqui: a aba **Previsão de Gastos** roda o
Prophet no servidor e pode levar alguns segundos por série.

## Passo a passo para a TI

1. **Localizar a config do container.** Em geral montada como volume, por exemplo
   `/opt/desid-nginx/conf.d/default.conf` (confirmar o caminho real do volume do
   container `desid-nginx`). Editar o arquivo dentro do bloco `server { ... }`.

2. **Inserir o snippet** acima.

3. **Validar a sintaxe** dentro do container:

   ```bash
   docker exec desid-nginx nginx -t
   ```

4. **Recarregar sem downtime:**

   ```bash
   docker exec desid-nginx nginx -s reload
   ```

5. **Validar o acesso** (a partir de um host da intranet):

   ```bash
   curl -I https://10.60.154.150/centraldepaineis/ceaf_1b/
   ```

   Espera-se `HTTP/1.1 200 OK`. Se retornar 502, verificar se o Shiny Server está
   ativo (`systemctl status shiny-server`) e se o painel está em
   `/srv/shiny-server/ceaf_1b/`.

## Observações

- O painel usa **paths relativos** e funciona corretamente sob o subpath
  `/centraldepaineis/ceaf_1b/` (sem hardcode de host).
- Não expor o painel diretamente (porta 3838) fora do reverse proxy.
