# mod_comparativo.R — Aba "Comparativo entre Estados > Gastos Estaduais".
# Compara UFs selecionadas: evolucao mensal, gasto total no periodo e gasto
# total per capita (usa a coluna populacao da base).

mod_comparativo_ui <- function(id, meta) {
  ns <- shiny::NS(id)
  meds0 <- c("Todos", meta$meds$medicamento[meta$meds$base == BASE_PADRAO])

  bslib::page_fillable(
    padding = 16,
    bslib::layout_columns(
      col_widths = bslib::breakpoints(sm = 12, lg = c(3, 9)),
      bslib::card(
        bslib::card_header("Parametros"),
        shiny::selectizeInput(
          ns("base"), "Fonte de Dados",
          choices = meta$bases, selected = BASE_PADRAO
        ),
        shiny::selectizeInput(ns("ano"), "Ano", choices = "Todos", selected = "Todos"),
        shinyWidgets::pickerInput(
          ns("ufs"), "Estados (UF)", choices = meta$ufs, multiple = TRUE,
          selected = utils::head(meta$ufs, 3),
          options = shinyWidgets::pickerOptions(
            actionsBox = TRUE, liveSearch = TRUE,
            noneSelectedText = "Selecione", maxOptions = 12
          )
        ),
        shiny::selectizeInput(
          ns("medicamento"), "Medicamento",
          choices = meds0, selected = "Todos"
        )
      ),
      htmltools::tagList(
        bslib::card(
          bslib::card_header("Evolucao mensal do gasto (R$)"),
          echarts4r::echarts4rOutput(ns("evolucao"), height = "350px")
        ),
        bslib::layout_columns(
          col_widths = c(6, 6),
          bslib::card(
            bslib::card_header("Gasto total no periodo (R$)"),
            echarts4r::echarts4rOutput(ns("total"), height = "300px")
          ),
          bslib::card(
            bslib::card_header("Gasto total per capita (R$)"),
            echarts4r::echarts4rOutput(ns("percapita"), height = "300px")
          )
        )
      )
    )
  )
}

mod_comparativo_server <- function(id, con, meta) {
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

    dados <- shiny::reactive({
      shiny::req(input$base, length(input$ufs) > 0)
      meds <- if (!is.null(input$medicamento) && input$medicamento != "Todos") {
        input$medicamento
      } else {
        character(0)
      }
      q <- build_query_compras(con, list(
        base = input$base, ano = validate_ano(input$ano),
        ufs = input$ufs, medicamentos = meds
      ))
      q <- dplyr::filter(q, !is.na(.data$valor))
      safe_collect(dplyr::select(q, "data", "estado", "valor", "populacao"))
    }) |>
      shiny::bindCache(filtros_cache_key(input$base, input$ano, input$ufs, input$medicamento))

    output$evolucao <- echarts4r::renderEcharts4r({
      df <- dados()
      shiny::req(nrow(df) > 0)
      df$mes <- lubridate::floor_date(df$data, "month")
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$mes, .data$estado),
        total = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      g <- dplyr::group_by(g, .data$estado)
      chart <- echarts4r::e_charts(g, mes)
      chart <- echarts4r::e_line(chart, total, symbol = "circle")
      chart <- echarts4r::e_color(chart, CHART_SERIES_COLORS)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_legend(chart, type = "scroll", bottom = 0)
    })

    output$total <- echarts4r::renderEcharts4r({
      df <- dados()
      shiny::req(nrow(df) > 0)
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$estado),
        total = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      g <- dplyr::arrange(g, dplyr::desc(.data$total))
      chart <- echarts4r::e_charts(g, estado)
      chart <- echarts4r::e_bar(chart, total, legend = FALSE, name = "Gasto total")
      chart <- echarts4r::e_color(chart, PALETTE$primary)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
    })

    output$percapita <- echarts4r::renderEcharts4r({
      df <- dados()
      shiny::req(nrow(df) > 0)
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$estado),
        total = sum(.data$valor, na.rm = TRUE),
        populacao = max(as.numeric(.data$populacao), na.rm = TRUE),
        .groups = "drop"
      )
      g$percapita <- ifelse(g$populacao > 0, g$total / g$populacao, NA_real_)
      g <- g[is.finite(g$percapita) & g$percapita > 0, , drop = FALSE]
      shiny::req(nrow(g) > 0)
      g <- dplyr::arrange(g, dplyr::desc(.data$percapita))
      chart <- echarts4r::e_charts(g, estado)
      chart <- echarts4r::e_bar(chart, percapita, legend = FALSE, name = "Gasto per capita")
      chart <- echarts4r::e_color(chart, PALETTE$primary_medium)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
    })
  })
}
