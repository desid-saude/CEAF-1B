# mod_economia.R — Aba "Precos > Economia Potencial".
# Estima quanto cada UF poderia ter economizado se tivesse comprado ao menor
# preco medio observado (benchmark). Grafico por UF + detalhamento e ranking.

mod_economia_ui <- function(id, meta) {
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
        shiny::selectInput(ns("ano"), "Ano", choices = "Todos", selected = "Todos"),
        htmltools::div(
          class = "kpi-card mt-2",
          style = sprintf("border-top-color:%s", PALETTE$accent_green),
          htmltools::tags$div(class = "kpi-label", "Economia estimada"),
          htmltools::tags$div(
            class = "kpi-value",
            style = sprintf("color:%s", PALETTE$accent_green),
            shiny::textOutput(ns("kpi_total"), inline = TRUE)
          ),
          htmltools::tags$div(
            class = "kpi-detail",
            shiny::textOutput(ns("info_benchmark"), inline = TRUE)
          )
        )
      ),
      bslib::card(
        bslib::card_header("Economia potencial por estado (R$)"),
        echarts4r::echarts4rOutput(ns("grafico"), height = "560px")
      )
    ),
    bslib::navset_card_tab(
      bslib::nav_panel("Detalhamento do benchmark", reactable::reactableOutput(ns("tabela"))),
      bslib::nav_panel("Ranking de economia potencial", reactable::reactableOutput(ns("ranking")))
    )
  )
}

mod_economia_server <- function(id, con, meta) {
  shiny::moduleServer(id, function(input, output, session) {
    # Fonte -> medicamento -> anos disponiveis.
    shiny::observe({
      meds <- meta$meds$medicamento[meta$meds$base == input$base]
      shiny::updateSelectizeInput(
        session, "medicamento",
        choices = meds, selected = selecao_valida(input$medicamento, meds)
      )
    }) |>
      shiny::bindEvent(input$base, ignoreInit = TRUE)

    shiny::observe({
      shiny::req(input$base, input$medicamento)
      q <- build_query_compras(con, list(base = input$base, medicamentos = input$medicamento))
      anos <- safe_collect(dplyr::distinct(dplyr::transmute(q, ano = lubridate::year(.data$data))))
      anos <- sort(unique(anos$ano), decreasing = TRUE)
      shiny::updateSelectInput(session, "ano", choices = c("Todos", anos), selected = "Todos")
    }) |>
      shiny::bindEvent(list(input$base, input$medicamento), ignoreInit = FALSE)

    # Economia por UF (benchmark = menor preco medio observado).
    calc <- shiny::reactive({
      shiny::req(input$base, input$medicamento)
      q <- build_query_compras(con, list(
        base = input$base, medicamentos = input$medicamento,
        ano = validate_ano(input$ano)
      ))
      q <- dplyr::filter(q, !is.na(.data$valor), !is.na(.data$quantidade), .data$quantidade > 0)
      g <- safe_collect(dplyr::summarise(
        dplyr::group_by(q, .data$estado),
        qtd_total = sum(.data$quantidade, na.rm = TRUE),
        gasto_real = sum(.data$valor, na.rm = TRUE),
        .groups = "drop"
      ))
      shiny::req(nrow(g) > 0)
      g$preco_medio <- g$gasto_real / g$qtd_total
      economia_benchmark(g)
    }) |>
      shiny::bindCache(filtros_cache_key(input$base, input$medicamento, input$ano))

    output$kpi_total <- shiny::renderText({
      res <- calc()
      shiny::req(!is.null(res))
      format_brl(sum(res$tabela$economia_potencial, na.rm = TRUE), abbrev = TRUE)
    })

    output$info_benchmark <- shiny::renderText({
      res <- calc()
      shiny::req(!is.null(res))
      sprintf("Benchmark: %s (%s)", res$ref$estado, format_brl(res$preco_ref))
    })

    output$grafico <- echarts4r::renderEcharts4r({
      res <- calc()
      shiny::req(!is.null(res))
      df <- res$tabela[res$tabela$economia_potencial > 1, , drop = FALSE]
      shiny::req(nrow(df) > 0)
      df <- dplyr::arrange(df, .data$economia_potencial)
      chart <- echarts4r::e_charts(df, estado)
      chart <- echarts4r::e_bar(
        chart, economia_potencial,
        legend = FALSE, name = "Economia potencial"
      )
      chart <- echarts4r::e_flip_coords(chart)
      chart <- echarts4r::e_color(chart, PALETTE$accent_green)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_grid(chart, left = 60)
    })

    output$tabela <- reactable::renderReactable({
      res <- calc()
      shiny::req(!is.null(res))
      df <- res$tabela[, c(
        "estado", "qtd_total", "preco_medio",
        "gasto_otimizado", "gasto_real", "economia_potencial"
      )]
      reactable::reactable(
        df,
        columns = list(
          estado = reactable::colDef(name = "UF", maxWidth = 80),
          qtd_total = col_num("Qtd. comprada"),
          preco_medio = col_brl("Preco medio pago"),
          gasto_otimizado = col_brl("Gasto no benchmark"),
          gasto_real = col_brl("Gasto real"),
          economia_potencial = col_brl("Economia potencial")
        ),
        defaultPageSize = 10, highlight = TRUE, striped = TRUE, resizable = TRUE
      )
    })

    # Ranking de economia potencial entre todos os medicamentos da base/ano.
    ranking <- shiny::reactive({
      shiny::req(input$base)
      q <- build_query_compras(con, list(base = input$base, ano = validate_ano(input$ano)))
      q <- dplyr::filter(q, !is.na(.data$valor), !is.na(.data$quantidade), .data$quantidade > 0)
      g <- safe_collect(dplyr::summarise(
        dplyr::group_by(q, .data$medicamento, .data$estado),
        qtd_total = sum(.data$quantidade, na.rm = TRUE),
        gasto_real = sum(.data$valor, na.rm = TRUE),
        .groups = "drop"
      ))
      shiny::req(nrow(g) > 0)
      g$preco_medio <- g$gasto_real / g$qtd_total
      partes <- split(g, g$medicamento)
      linhas <- lapply(names(partes), function(med) {
        res <- economia_benchmark(partes[[med]])
        if (is.null(res)) {
          return(NULL)
        }
        data.frame(
          medicamento = med,
          gasto_real = sum(res$tabela$gasto_real, na.rm = TRUE),
          economia_potencial = sum(res$tabela$economia_potencial, na.rm = TRUE),
          preco_benchmark = res$preco_ref,
          estado_benchmark = res$ref$estado,
          stringsAsFactors = FALSE
        )
      })
      out <- do.call(rbind, linhas)
      out <- out[!is.na(out$economia_potencial) & out$economia_potencial > 0, , drop = FALSE]
      dplyr::arrange(out, dplyr::desc(.data$economia_potencial))
    }) |>
      shiny::bindCache(filtros_cache_key(input$base, input$ano))

    output$ranking <- reactable::renderReactable({
      df <- ranking()
      shiny::req(nrow(df) > 0)
      reactable::reactable(
        df,
        columns = list(
          medicamento = reactable::colDef(name = "Medicamento", minWidth = 180),
          gasto_real = col_brl("Gasto real"),
          economia_potencial = col_brl("Economia potencial"),
          preco_benchmark = col_brl("Preco benchmark"),
          estado_benchmark = reactable::colDef(name = "UF benchmark", maxWidth = 110)
        ),
        defaultPageSize = 10, searchable = TRUE, highlight = TRUE, striped = TRUE
      )
    })
  })
}
