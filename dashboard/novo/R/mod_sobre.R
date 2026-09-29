# mod_sobre.R — Aba "Sobre". Renderiza inst/content/sobre.md com metadados
# (versao, atualizacao, contato) interpolados de globals.R.

mod_sobre_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::div(class = "content-page", shiny::uiOutput(ns("conteudo")))
}

mod_sobre_server <- function(id) {
  shiny::moduleServer(id, function(input, output, session) {
    output$conteudo <- shiny::renderUI({
      md <- readLines(app_sys("content", "sobre.md"), encoding = "UTF-8", warn = FALSE)
      md <- gsub("{{VERSAO}}", APP_VERSION, md, fixed = TRUE)
      md <- gsub("{{ATUALIZACAO}}", APP_UPDATED, md, fixed = TRUE)
      md <- gsub("{{CONTATO}}", APP_CONTACT, md, fixed = TRUE)
      md <- gsub("{{CENTRAL_URL}}", APP_CENTRAL_URL, md, fixed = TRUE)
      html <- markdown::mark_html(text = md, template = FALSE)
      htmltools::div(class = "content-md", htmltools::HTML(html))
    })
  })
}
