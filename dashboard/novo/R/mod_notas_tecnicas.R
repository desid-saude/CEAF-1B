# mod_notas_tecnicas.R — Aba "Notas Tecnicas". Renderiza o markdown
# inst/content/notas_tecnicas.md (metodologia, fontes, calculos, limitacoes).

mod_notas_tecnicas_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::div(class = "content-page", shiny::uiOutput(ns("conteudo")))
}

mod_notas_tecnicas_server <- function(id) {
  shiny::moduleServer(id, function(input, output, session) {
    output$conteudo <- shiny::renderUI({
      render_markdown_file(app_sys("content", "notas_tecnicas.md"))
    })
  })
}
