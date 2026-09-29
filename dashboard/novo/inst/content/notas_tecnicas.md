## Notas Técnicas

Esta seção descreve os procedimentos técnicos adotados para o tratamento, a
organização, a construção e a atualização das informações apresentadas no
painel de monitoramento das aquisições do **Grupo 1B do Componente Especializado
da Assistência Farmacêutica (CEAF 1B)**. O objetivo é garantir transparência
metodológica e permitir a compreensão das decisões adotadas e das limitações
inerentes aos dados utilizados.

### Fontes de dados

O painel é construído e atualizado a partir de:

- Informações de aquisições de medicamentos fornecidas pelos governos estaduais
  por meio da **Lei de Acesso à Informação (LAI)** — Lei nº 12.527, de 18 de
  novembro de 2011;
- Informações coletadas do
  [Portal Nacional de Contratações Públicas](https://www.gov.br/pncp/pt-br) **(PNCP)**;
- Informações coletadas do
  [Banco de Preços em Saúde](https://www.gov.br/saude/pt-br/acesso-a-informacao/banco-de-precos) **(BPS)**.

As fontes referem-se à compra pública, mas **não são diretamente comparáveis**
entre si — sua utilização deve ocorrer de forma separada (filtro "Fonte de Dados").
Os **repasses federais** têm origem no **FNS — Fundo Nacional de Saúde**.

### Processamento e tratamento

Após a coleta, realiza-se a padronização automatizada dos nomes e apresentações
dos medicamentos conforme as normas da
[RENAME](https://www.gov.br/saude/pt-br/composicao/sectics/rename), reduzindo
inconsistências e duplicações. Os preços podem ser deflacionados pelo
**Índice Nacional de Preços ao Consumidor Amplo (IPCA/IBGE)** para garantir
comparabilidade ao longo do tempo.

### Cálculos e indicadores

- **Preço médio ponderado:** razão entre o valor total gasto e a quantidade total
  adquirida, de modo que compras maiores tenham maior peso no preço final.
- **Evolução acumulada:** soma corrente do gasto ao longo do tempo, evidenciando
  tendências e o ritmo de crescimento por recorte.
- **Classificação ABC (Análise de Pareto):** os medicamentos são ordenados pela
  participação no valor total, classificando-se em A (≤ 80% acumulado), B (≤ 95%)
  e C (≤ 100%), o que auxilia a priorização da gestão.
- **Previsão de gastos:** modelo de séries temporais **Prophet**, que decompõe a
  série em tendência e sazonalidade anual e gera projeções com intervalos de
  incerteza (cenários mínimo e máximo).
- **Economia potencial:** estima quanto cada unidade da federação poderia ter
  economizado caso tivesse adquirido cada medicamento pelo menor preço médio
  observado na amostra (**benchmark**), num cenário sem assimetria de informação.
- **Curva de Lorenz e Gini:** representação da desigualdade na distribuição do
  valor entre os fornecedores, calculada com o pacote consagrado `ineq`. Quanto
  mais a curva se afasta da diagonal de igualdade, maior a concentração.
- **CR4 / CR8:** participação de mercado acumulada das 4 e das 8 maiores empresas.
- **Índice Herfindahl-Hirschman (IHH):** soma dos quadrados das participações de
  mercado; varia de próximo de 0 (concorrência perfeita) a 10.000 (monopólio).

### Periodicidade de atualização

O painel é atualizado com frequência a partir de Portais da Transparência, FTP ou
APIs dos governos estaduais e, quando essas fontes estão indisponíveis, via Lei de
Acesso à Informação. Os dados do PNCP são coletados sistematicamente por raspagem
da base pública do próprio portal.

### Limitações conhecidas

- As fontes LAI, PNCP e BPS não são comparáveis entre si.
- A previsão depende de histórico mínimo por medicamento; séries curtas podem não
  gerar projeção.
- O indicador de economia potencial pressupõe o menor preço observado como
  alcançável por todas as UFs, o que é uma simplificação analítica.
