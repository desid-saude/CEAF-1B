# mod_concentracao.R — Aba "Fornecedores > Concentracao de Mercado".
# Concentracao do mercado fornecedor: curva de Lorenz, indicadores CR4/CR8/IHH
# e market-share dos 10 maiores fornecedores.

mod_concentracao_ui <- function(id, meta) {
  ns <- shiny::NS(id)
  meds0 <- c("Todos", meta$meds$medicamento[meta$meds$base == BASE_PADRAO])

  bslib::page_sidebar(
    padding = 16,
    sidebar = bslib::sidebar(
      width = 320,
      title = htmltools::tags$span(class = "sidebar-title", "Parametros"),
      shiny::selectizeInput(
        ns("base"), "Fonte de Dados",
        choices = meta$bases, selected = BASE_PADRAO
      ),
      shiny::selectizeInput(ns("ano"), "Ano", choices = "Todos", selected = "Todos"),
      shiny::selectizeInput(
        ns("medicamento"), "Medicamento",
        choices = meds0, selected = "Todos"
      ),
      shinyWidgets::pickerInput(
        ns("ufs"), "Estados (UF)", choices = meta$ufs, multiple = TRUE,
        options = shinyWidgets::pickerOptions(
          actionsBox = TRUE, liveSearch = TRUE, noneSelectedText = "Todos"
        )
      )
    ),
    bslib::layout_columns(
      col_widths = bslib::breakpoints(sm = 12, lg = c(6, 6, 12)),
      bslib::card(
        bslib::card_header("Curva de Lorenz (fornecedores)"),
        echarts4r::echarts4rOutput(ns("grafico_lorenz"), height = "420px")
      ),
      bslib::card(
        bslib::card_header("Indicadores de concentracao de mercado"),
        reactable::reactableOutput(ns("tabela_indicadores"))
      ),
      bslib::card(
        bslib::card_header("Market-share dos 10 maiores fornecedores"),
        echarts4r::echarts4rOutput(ns("grafico_share"), height = "420px")
      )
    )
  )
}

mod_concentracao_server <- function(id, con, meta) {
  shiny::moduleServer(id, function(input, output, session) {
    shiny::observe({
      shiny::req(input$base)
      q <- build_query_compras(con, list(base = input$base))
      anos <- safe_collect(dplyr::distinct(dplyr::transmute(q, ano = lubridate::year(.data$data))))
      anos <- sort(unique(anos$ano), decreasing = TRUE)
      opcoes_ano <- c("Todos", as.character(anos))
      shiny::updateSelectizeInput(
        session, "ano",
        choices = opcoes_ano, selected = selecao_valida(input$ano, opcoes_ano)
      )
      meds <- c("Todos", meta$meds$medicamento[meta$meds$base == input$base])
      shiny::updateSelectizeInput(
        session, "medicamento",
        choices = meds, selected = selecao_valida(input$medicamento, meds)
      )
    }) |>
      shiny::bindEvent(input$base, ignoreInit = TRUE)

    # Valor total por fornecedor no recorte.
    por_fornecedor <- shiny::reactive({
      shiny::req(input$base)
      meds <- if (!is.null(input$medicamento) && input$medicamento != "Todos") {
        input$medicamento
      } else {
        character(0)
      }
      q <- build_query_compras(con, list(
        base = input$base, ano = validate_ano(input$ano),
        ufs = input$ufs, medicamentos = meds, fornecedor_valido = TRUE
      ))
      q <- dplyr::filter(q, !is.na(.data$valor))
      g <- safe_collect(dplyr::summarise(
        dplyr::group_by(q, .data$fornecedor),
        valor = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      ))
      g[!is.na(g$valor) & g$valor > 0, , drop = FALSE]
    }) |>
      shiny::bindCache(filtros_cache_key(input$base, input$ano, input$ufs, input$medicamento))

    output$grafico_lorenz <- echarts4r::renderEcharts4r({
      g <- por_fornecedor()
      shiny::req(nrow(g) > 1)
      ld <- lorenz_points(g$valor)
      ld$igualdade <- ld$p
      chart <- echarts4r::e_charts(ld, p)
      chart <- echarts4r::e_area(chart, L, name = "Curva de Lorenz", color = PALETTE$primary)
      chart <- echarts4r::e_line(
        chart, igualdade,
        name = "Igualdade perfeita", color = PALETTE$neutral,
        lineStyle = list(type = "dashed"), symbol = "none"
      )
      chart <- echarts4r::e_x_axis(
        chart,
        name = "Fornecedores (acumulado)", min = 0, max = 1,
        axisLabel = list(formatter = js_fmt_pct_prop())
      )
      chart <- echarts4r::e_y_axis(
        chart,
        name = "Valor (acumulado)", min = 0, max = 1,
        axisLabel = list(formatter = js_fmt_pct_prop())
      )
      chart <- echarts4r::e_tooltip(chart, trigger = "axis")
      echarts4r::e_legend(chart, bottom = 0)
    })

    output$tabela_indicadores <- reactable::renderReactable({
      g <- por_fornecedor()
      shiny::req(nrow(g) > 0)
      m <- market_concentration(g$valor)
      tab <- data.frame(
        indicador = c("CR4", "CR8", "IHH (0-10.000)", "IHH (0-1)", "Nº de fornecedores"),
        valor = c(
          format_percent_br(100 * m$cr4),
          format_percent_br(100 * m$cr8),
          format_number_br(m$ihh_10000, 0),
          format_number_br(m$ihh_1, 4),
          format_number_br(m$n)
        ),
        stringsAsFactors = FALSE
      )
      reactable::reactable(
        tab,
        columns = list(
          indicador = reactable::colDef(name = "Indicador"),
          valor = reactable::colDef(name = "Valor", align = "right")
        ),
        pagination = FALSE, highlight = TRUE, striped = TRUE
      )
    })

    output$grafico_share <- echarts4r::renderEcharts4r({
      g <- por_fornecedor()
      shiny::req(nrow(g) > 0)
      total <- sum(g$valor, na.rm = TRUE)
      g$share <- 100 * g$valor / total
      g <- utils::head(dplyr::arrange(g, dplyr::desc(.data$share)), 10)
      chart <- echarts4r::e_charts(g, fornecedor)
      chart <- echarts4r::e_pie(chart, share, radius = c("45%", "70%"), name = "Market-share")
      chart <- echarts4r::e_color(chart, CHART_SERIES_COLORS)
      chart <- echarts4r::e_tooltip(chart, valueFormatter = js_fmt_pct())
      echarts4r::e_legend(chart, type = "scroll", bottom = 0)
    })
  })
}
