# mod_precos.R — Aba "Precos > Evolucao e Distribuicao".
# Preco medio ponderado de um medicamento: KPI, ranking por UF, evolucao anual
# por UF e distribuicao espacial (mapa coropletico do Brasil).

mod_precos_ui <- function(id, meta) {
  ns <- shiny::NS(id)
  meds0 <- meta$meds$medicamento[meta$meds$base == BASE_PADRAO]

  bslib::page_fillable(
    padding = 16,
    bslib::layout_columns(
      col_widths = bslib::breakpoints(sm = 12, lg = c(6, 6)),
      htmltools::tagList(
        bslib::layout_columns(
          col_widths = c(6, 6),
          bslib::card(
            bslib::card_header("Parametros"),
            shiny::selectizeInput(
              ns("base"), "Fonte de Dados",
              choices = meta$bases, selected = BASE_PADRAO
            ),
            shiny::selectizeInput(
              ns("medicamento"), "Medicamento",
              choices = meds0, selected = meds0[1]
            ),
            shinyWidgets::pickerInput(
              ns("ufs"), "Estados (UF)", choices = meta$ufs, multiple = TRUE,
              options = shinyWidgets::pickerOptions(
                actionsBox = TRUE, liveSearch = TRUE, noneSelectedText = "Todos"
              )
            ),
            htmltools::div(
              class = "kpi-card mt-2",
              htmltools::tags$div(class = "kpi-label", "Preco medio ponderado"),
              htmltools::tags$div(
                class = "kpi-value",
                shiny::textOutput(ns("kpi_media"), inline = TRUE)
              )
            )
          ),
          bslib::card(
            bslib::card_header("Ranking por estado (UF)"),
            echarts4r::echarts4rOutput(ns("grafico_ranking"), height = "430px")
          )
        ),
        bslib::card(
          bslib::card_header("Evolucao do preco medio (R$)"),
          echarts4r::echarts4rOutput(ns("grafico_evolucao"), height = "340px")
        )
      ),
      bslib::card(
        bslib::card_header("Distribuicao espacial do preco medio"),
        echarts4r::echarts4rOutput(ns("mapa"), height = "700px")
      )
    )
  )
}

mod_precos_server <- function(id, con, meta) {
  shiny::moduleServer(id, function(input, output, session) {
    shiny::observe({
      meds <- meta$meds$medicamento[meta$meds$base == input$base]
      shiny::updateSelectizeInput(
        session, "medicamento",
        choices = meds, selected = selecao_valida(input$medicamento, meds)
      )
    }) |>
      shiny::bindEvent(input$base, ignoreInit = TRUE)

    dados <- shiny::reactive({
      shiny::req(input$base, input$medicamento)
      q <- build_query_compras(con, list(
        base = input$base, medicamentos = input$medicamento, ufs = input$ufs
      ))
      q <- dplyr::filter(q, !is.na(.data$valor), !is.na(.data$quantidade), .data$quantidade > 0)
      safe_collect(dplyr::select(q, "data", "estado", "valor", "quantidade"))
    }) |>
      shiny::bindCache(filtros_cache_key(input$base, input$medicamento, input$ufs))

    output$kpi_media <- shiny::renderText({
      df <- dados()
      shiny::req(nrow(df) > 0)
      format_brl(weighted_price(df$valor, df$quantidade))
    })

    # Preco medio ponderado por UF.
    por_uf <- shiny::reactive({
      df <- dados()
      shiny::req(nrow(df) > 0)
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$estado),
        preco = sum(.data$valor, na.rm = TRUE) / sum(.data$quantidade, na.rm = TRUE),
        .groups = "drop"
      )
      g[is.finite(g$preco), , drop = FALSE]
    })

    output$grafico_ranking <- echarts4r::renderEcharts4r({
      g <- dplyr::arrange(por_uf(), .data$preco)
      shiny::req(nrow(g) > 0)
      chart <- echarts4r::e_charts(g, estado)
      chart <- echarts4r::e_bar(chart, preco, legend = FALSE, name = "Preco medio")
      chart <- echarts4r::e_flip_coords(chart)
      chart <- echarts4r::e_color(chart, PALETTE$primary_medium)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_grid(chart, left = 60)
    })

    output$grafico_evolucao <- echarts4r::renderEcharts4r({
      df <- dados()
      shiny::req(nrow(df) > 0)
      df$ano <- as.character(lubridate::year(df$data))
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$ano, .data$estado),
        preco = sum(.data$valor, na.rm = TRUE) / sum(.data$quantidade, na.rm = TRUE),
        .groups = "drop"
      )
      g <- g[is.finite(g$preco), , drop = FALSE]
      shiny::req(nrow(g) > 0)
      g <- dplyr::group_by(g, .data$estado)
      chart <- echarts4r::e_charts(g, ano)
      chart <- echarts4r::e_line(chart, preco)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_legend(chart, type = "scroll", bottom = 0)
    })

    output$mapa <- echarts4r::renderEcharts4r({
      g <- por_uf()
      shiny::req(nrow(g) > 0)
      df <- data.frame(estado = g$estado, valor = g$preco)
      chart <- echarts_mapa_uf(
        df, meta$geojson, valor_label = "Preco medio",
        formatter = js_fmt_brl(), cor_alta = PALETTE$primary
      )
      shiny::validate(shiny::need(
        !is.null(chart),
        "Malha geografica indisponivel (gere o GeoJSON em data-raw/prepare_data.R)."
      ))
      chart
    })
  })
}
