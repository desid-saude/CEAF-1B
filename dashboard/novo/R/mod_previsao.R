# mod_previsao.R — Aba "Gastos > Previsao de Gastos".
# Projecao mensal do gasto por medicamento via Prophet (tendencia + sazonalidade
# anual), com intervalo de incerteza. Serie historica x previsao em echarts4r.

mod_previsao_ui <- function(id, meta) {
  ns <- shiny::NS(id)
  meds0 <- meta$meds$medicamento[meta$meds$base == BASE_PADRAO]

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
        shiny::selectizeInput(
          ns("medicamento"), "Medicamento",
          choices = meds0, selected = meds0[1]
        ),
        shiny::sliderInput(
          ns("horizonte"), "Meses de projecao",
          min = 3, max = 12, value = 6, step = 1
        ),
        htmltools::div(
          class = "kpi-card mt-2",
          htmltools::tags$div(class = "kpi-label", "Gasto total previsto"),
          htmltools::tags$div(
            class = "kpi-value",
            shiny::textOutput(ns("kpi_total"), inline = TRUE)
          )
        )
      ),
      bslib::card(
        bslib::card_header("Projecao dos gastos"),
        echarts4r::echarts4rOutput(ns("grafico"), height = "520px")
      )
    ),
    bslib::card(
      bslib::card_header("Detalhamento dos valores projetados"),
      reactable::reactableOutput(ns("tabela"))
    )
  )
}

mod_previsao_server <- function(id, con, meta) {
  shiny::moduleServer(id, function(input, output, session) {
    shiny::observe({
      meds <- meta$meds$medicamento[meta$meds$base == input$base]
      shiny::updateSelectizeInput(
        session, "medicamento",
        choices = meds, selected = selecao_valida(input$medicamento, meds)
      )
    }) |>
      shiny::bindEvent(input$base, ignoreInit = TRUE)

    # Serie mensal historica (cacheada por base + medicamento).
    historico <- shiny::reactive({
      shiny::req(input$base, input$medicamento)
      q <- build_query_compras(con, list(base = input$base, medicamentos = input$medicamento))
      q <- dplyr::filter(q, !is.na(.data$valor), !is.na(.data$data))
      df <- safe_collect(dplyr::select(q, "data", "valor"))
      shiny::req(nrow(df) > 0)
      df$mes <- lubridate::floor_date(df$data, "month")
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$mes),
        valor = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      dplyr::arrange(g, .data$mes)
    }) |>
      shiny::bindCache(filtros_cache_key(input$base, input$medicamento))

    previsao <- shiny::reactive({
      hist <- historico()
      shiny::req(nrow(hist) >= 4) # Prophet precisa de historico minimo
      dfp <- data.frame(ds = as.Date(hist$mes), y = hist$valor)
      resultado <- tryCatch({
        m <- prophet::prophet(
          dfp, daily.seasonality = FALSE, weekly.seasonality = FALSE,
          yearly.seasonality = TRUE
        )
        futuro <- prophet::make_future_dataframe(m, periods = input$horizonte, freq = "month")
        fcst <- stats::predict(m, futuro)
        fcst
      }, error = function(e) {
        logger::log_error(paste("Falha no Prophet:", conditionMessage(e)))
        NULL
      })
      shiny::validate(shiny::need(
        !is.null(resultado),
        "Nao foi possivel gerar a previsao para esta serie."
      ))
      out <- data.frame(
        ds = as.Date(resultado$ds),
        yhat = pmax(0, resultado$yhat),
        yhat_lower = pmax(0, resultado$yhat_lower),
        yhat_upper = pmax(0, resultado$yhat_upper)
      )
      out <- dplyr::left_join(out, dfp, by = "ds")
      out$tipo <- ifelse(is.na(out$y), "Previsao", "Historico")
      out
    })

    output$grafico <- echarts4r::renderEcharts4r({
      df <- previsao()
      shiny::req(nrow(df) > 0)
      # Colunas separadas para historico e previsao (linha continua x tracejada).
      df$historico <- ifelse(df$tipo == "Historico", ifelse(is.na(df$y), df$yhat, df$y), NA_real_)
      df$projetado <- ifelse(df$tipo == "Previsao", df$yhat, NA_real_)
      # Emenda visual: liga o ultimo ponto historico ao inicio da previsao.
      idx_ultimo_hist <- max(which(df$tipo == "Historico"))
      if (is.finite(idx_ultimo_hist)) df$projetado[idx_ultimo_hist] <- df$historico[idx_ultimo_hist]
      df$li <- ifelse(df$tipo == "Previsao", df$yhat_lower, NA_real_)
      df$ls <- ifelse(df$tipo == "Previsao", df$yhat_upper, NA_real_)

      chart <- echarts4r::e_charts(df, ds)
      chart <- echarts4r::e_line(chart, historico, name = "Historico", symbol = "circle")
      chart <- echarts4r::e_line(
        chart, projetado,
        name = "Previsao", lineStyle = list(type = "dashed")
      )
      chart <- echarts4r::e_band2(
        chart, li, ls,
        name = "Intervalo", color = FORECAST_COLORS[["previsao"]],
        itemStyle = list(opacity = 0.15)
      )
      chart <- echarts4r::e_color(
        chart,
        c(FORECAST_COLORS[["historico"]], FORECAST_COLORS[["previsao"]])
      )
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      chart <- echarts4r::e_legend(chart, bottom = 0)
      echarts4r::e_grid(chart, bottom = 60, left = 80)
    })

    output$tabela <- reactable::renderReactable({
      df <- previsao()
      df <- df[df$tipo == "Previsao", c("ds", "yhat", "yhat_lower", "yhat_upper")]
      shiny::req(nrow(df) > 0)
      df$ds <- format_mes_ano_br(df$ds)
      reactable::reactable(
        df,
        columns = list(
          ds = reactable::colDef(name = "Mes de referencia"),
          yhat = col_brl("Valor previsto"),
          yhat_lower = col_brl("Cenario minimo"),
          yhat_upper = col_brl("Cenario maximo")
        ),
        defaultPageSize = 12, highlight = TRUE, striped = TRUE
      )
    })

    output$kpi_total <- shiny::renderText({
      df <- previsao()
      total <- sum(df$yhat[df$tipo == "Previsao"], na.rm = TRUE)
      format_brl(total, abbrev = TRUE)
    })
  })
}
