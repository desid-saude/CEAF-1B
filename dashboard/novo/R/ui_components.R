# ui_components.R — funcoes UI reutilizaveis (prefixo ui_). Sempre via
# htmltools::tags, nunca paste0() para HTML.

# URL de um asset estatico registrado em "assets" (ver addResourcePath em app.R).
asset_url <- function(path) {
  file.path("assets", path)
}

# Skip-link de acessibilidade "Ir para conteudo principal".
ui_skip_link <- function(target = "#main-content") {
  htmltools::tags$a(
    href = target,
    class = "skip-link",
    "Ir para o conteudo principal"
  )
}

# Marca na barra de titulos do page_navbar.
ui_navbar_brand <- function() {
  htmltools::tags$span(
    class = "app-navbar-brand-wrap",
    htmltools::tags$img(
      src = asset_url("img/marca_ms_defeso.png"),
      class = "app-navbar-brand",
      alt = "SUS - Ministerio da Saude"
    ),
    htmltools::tags$span(class = "visually-hidden", APP_TITLE)
  )
}

# Overlay de carregamento exibido ate a primeira renderizacao completa do app.
ui_app_loader <- function() {
  htmltools::tags$div(
    id = "app-loading-overlay",
    class = "app-loading-overlay",
    `aria-live` = "polite",
    `aria-label` = "Carregando painel",
    htmltools::tags$div(
      class = "app-loading-card",
      htmltools::tags$div(class = "app-loading-spinner", `aria-hidden` = "true"),
      htmltools::tags$p(class = "app-loading-title", "Carregando painel"),
      htmltools::tags$p(
        class = "app-loading-subtitle",
        "Aguarde enquanto os indicadores sao preparados."
      )
    )
  )
}

# Cabecalho institucional: titulo do painel + familia tematica em fundo claro,
# e botao "Voltar para a central" no canto superior direito.
ui_app_header <- function() {
  htmltools::tags$header(
    class = "app-header",
    htmltools::tags$div(
      class = "app-header-titles",
      htmltools::tags$span(class = "app-header-family", APP_FAMILY),
      htmltools::tags$span(class = "app-header-title", APP_TITLE)
    ),
    htmltools::tags$div(
      class = "app-header-actions",
      htmltools::tags$a(
        href = APP_CENTRAL_URL,
        class = "btn btn-outline-secondary btn-sm",
        "Voltar para a central"
      )
    )
  )
}

# Rodape institucional claro, com fonte e versao.
ui_app_footer <- function() {
  htmltools::tags$footer(
    class = "app-footer",
    htmltools::tags$div(
      class = "app-footer-meta",
      htmltools::tags$span(
        class = "app-footer-source",
        "Fonte: LAI (governos estaduais), PNCP e BPS. Repasses: FNS. Malha: IBGE."
      ),
      htmltools::tags$span(
        class = "app-footer-version",
        sprintf("Versao %s - Atualizado em %s", APP_VERSION, APP_UPDATED)
      )
    )
  )
}

# Cabecalho de secao/grafico: titulo + subtitulo descritor.
ui_section_header <- function(title, subtitle = NULL) {
  htmltools::tags$div(
    class = "section-header",
    htmltools::tags$h3(class = "section-title", title),
    if (!is.null(subtitle)) {
      htmltools::tags$p(class = "section-subtitle", subtitle)
    }
  )
}

# Card de KPI: rotulo (topo), numero grande (centro), detalhe (base) e icone
# "i" com tooltip. `value` e `detail` podem ser textOutput/uiOutput.
ui_kpi_card <- function(label, value, detail = NULL, tooltip = NULL) {
  info_icon <- if (!is.null(tooltip)) {
    htmltools::tags$span(
      class = "kpi-info",
      `data-bs-toggle` = "tooltip",
      title = tooltip,
      `aria-label` = tooltip,
      tabindex = "0",
      "i"
    )
  }
  htmltools::tags$div(
    class = "kpi-card",
    htmltools::tags$div(
      class = "kpi-card-top",
      htmltools::tags$span(class = "kpi-label", label),
      info_icon
    ),
    htmltools::tags$div(class = "kpi-value", value),
    if (!is.null(detail)) htmltools::tags$div(class = "kpi-detail", detail)
  )
}

# Linha de cards de KPI no topo da area de conteudo.
ui_kpi_row <- function(...) {
  htmltools::tags$div(class = "kpi-row", ...)
}

# Renderiza um arquivo .md como fragmento HTML (abas Notas Tecnicas e Sobre).
render_markdown_file <- function(path) {
  if (!file.exists(path)) {
    return(htmltools::tags$p("Conteudo indisponivel."))
  }
  md <- readLines(path, encoding = "UTF-8", warn = FALSE)
  html <- markdown::mark_html(text = md, template = FALSE)
  htmltools::div(
    class = "content-md",
    htmltools::HTML(html)
  )
}
