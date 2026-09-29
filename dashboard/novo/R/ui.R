# ui.R — montagem da UI principal (bslib::page_navbar).
# Quatro grupos de indicadores (nav_menu) + Notas Tecnicas e Sobre. Cada modulo
# traz seus proprios filtros (sidebar/parametros), por serem recortes distintos.
# Cabecalho e rodape institucionais; loader e skip-link de acessibilidade.

app_ui <- function(meta) {
  bslib::page_navbar(
    title = ui_navbar_brand(),
    id = "nav",
    theme = app_theme(),
    lang = "pt-BR",
    window_title = paste(APP_TITLE, "- Painel DESID"),
    fillable = FALSE,
    header = htmltools::tagList(
      ui_skip_link(),
      ui_app_loader(),
      shinyjs::useShinyjs(),
      htmltools::tags$head(
        htmltools::tags$link(
          rel = "icon", href = asset_url("img/favicon.png"), type = "image/png"
        ),
        htmltools::tags$script(src = asset_url("js/custom.js"))
      ),
      ui_app_header()
    ),

    bslib::nav_menu(
      title = "Analise de Gastos",
      bslib::nav_panel(
        "Visao Geral",
        htmltools::tags$div(id = "main-content", mod_visao_geral_ui("visao_geral", meta))
      ),
      bslib::nav_panel("Previsao de Gastos", mod_previsao_ui("previsao", meta))
    ),
    bslib::nav_menu(
      title = "Analise de Precos",
      bslib::nav_panel("Evolucao e Distribuicao", mod_precos_ui("precos", meta)),
      bslib::nav_panel("Economia Potencial", mod_economia_ui("economia", meta))
    ),
    bslib::nav_menu(
      title = "Analise de Fornecedores",
      bslib::nav_panel("Perfil", mod_fornecedores_ui("fornecedores", meta)),
      bslib::nav_panel("Concentracao de Mercado", mod_concentracao_ui("concentracao", meta))
    ),
    bslib::nav_menu(
      title = "Comparativo entre Estados",
      bslib::nav_panel("Gastos Estaduais", mod_comparativo_ui("comparativo", meta)),
      bslib::nav_panel("Repasses Federais", mod_repasses_ui("repasses", meta))
    ),

    bslib::nav_spacer(),
    bslib::nav_panel("Notas Tecnicas", mod_notas_tecnicas_ui("notas")),
    bslib::nav_panel("Sobre", mod_sobre_ui("sobre")),
    footer = ui_app_footer()
  )
}
