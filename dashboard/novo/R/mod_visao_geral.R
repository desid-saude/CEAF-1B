# mod_visao_geral.R — Aba "Gastos > Visao Geral".
# Filtros globais (fonte, periodo, UF, medicamento) na sidebar; KPIs e um
# conjunto de visualizacoes: tabela agregada, top 5, evolucao acumulada,
# comparativo periodico (tri/mes/ano), Classificacao ABC (Pareto) e base completa.

mod_visao_geral_ui <- function(id, meta) {
  ns <- shiny::NS(id)
  meds0 <- meta$meds$medicamento[meta$meds$base == BASE_PADRAO]

  bslib::page_sidebar(
    class = "p-0",
    sidebar = bslib::sidebar(
      width = 300,
      title = htmltools::tags$span(class = "sidebar-title", "Filtros"),
      shiny::selectizeInput(
        ns("base"), "Fonte de Dados",
        choices = meta$bases, selected = BASE_PADRAO
      ),
      shiny::dateRangeInput(
        ns("datas"), "Periodo",
        start = meta$datas$min, end = meta$datas$max,
        min = meta$datas$min, max = meta$datas$max,
        format = "dd/mm/yyyy", separator = " ate ", language = "pt-BR"
      ),
      shinyWidgets::pickerInput(
        ns("ufs"), "Unidade Federativa",
        choices = meta$ufs, multiple = TRUE,
        options = shinyWidgets::pickerOptions(
          actionsBox = TRUE, liveSearch = TRUE, noneSelectedText = "Todas"
        )
      ),
      shinyWidgets::pickerInput(
        ns("medicamentos"), "Medicamento",
        choices = meds0, multiple = TRUE,
        options = shinyWidgets::pickerOptions(
          actionsBox = TRUE, liveSearch = TRUE, noneSelectedText = "Todos",
          maxOptions = 3000
        )
      ),
      shiny::actionButton(
        ns("aplicar"), "Aplicar filtros",
        class = "btn btn-primary w-100", icon = shiny::icon("filter")
      ),
      shiny::actionButton(
        ns("limpar"), "Limpar filtros",
        class = "btn btn-outline-secondary w-100 mt-2", icon = shiny::icon("eraser")
      )
    ),
    htmltools::div(
      class = "px-3 py-2",
      ui_kpi_row(
        ui_kpi_card(
          "Gasto total", shiny::textOutput(ns("kpi_gasto"), inline = TRUE),
          tooltip = "Soma do valor das compras no periodo e recortes filtrados."
        ),
        ui_kpi_card(
          "Itens comprados", shiny::textOutput(ns("kpi_itens"), inline = TRUE),
          tooltip = "Soma das quantidades adquiridas no recorte."
        ),
        ui_kpi_card(
          "Medicamentos distintos", shiny::textOutput(ns("kpi_meds"), inline = TRUE),
          tooltip = "Numero de medicamentos distintos com compras no recorte."
        ),
        ui_kpi_card(
          "Nº de compras", shiny::textOutput(ns("kpi_compras"), inline = TRUE),
          tooltip = "Numero de registros de compra no recorte."
        )
      ),
      bslib::navset_card_underline(
        bslib::nav_panel(
          "Visao Geral",
          bslib::layout_columns(
            col_widths = c(12, 12),
            bslib::card(
              bslib::card_header("Dados agrupados por fornecedor e medicamento"),
              reactable::reactableOutput(ns("tabela_agregada"))
            ),
            bslib::card(
              bslib::card_header("Top 5 - maior valor gasto por medicamento"),
              echarts4r::echarts4rOutput(ns("grafico_top5"), height = "320px")
            )
          )
        ),
        bslib::nav_panel(
          "Evolucao Acumulada",
          bslib::card(
            full_screen = TRUE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center flex-wrap gap-2",
              htmltools::div("Crescimento acumulado do gasto"),
              shiny::selectInput(
                ns("periodo_acumulado"), label = NULL,
                choices = c(
                  "Todo o periodo" = 0, "Ultimos 6 meses" = 6,
                  "Ultimos 12 meses" = 12, "Ultimos 24 meses" = 24
                ),
                selected = 0, width = "180px"
              )
            ),
            echarts4r::echarts4rOutput(ns("grafico_acumulado"), height = "420px")
          )
        ),
        bslib::nav_panel(
          "Comparativo Periodico",
          bslib::card(
            bslib::card_header("Consolidado trimestral"),
            echarts4r::echarts4rOutput(ns("grafico_trimestral"), height = "300px")
          ),
          bslib::layout_columns(
            col_widths = bslib::breakpoints(sm = 12, md = 6),
            bslib::card(
              bslib::card_header("Consolidado mensal"),
              echarts4r::echarts4rOutput(ns("grafico_mensal"), height = "300px")
            ),
            bslib::card(
              bslib::card_header("Consolidado anual"),
              echarts4r::echarts4rOutput(ns("grafico_anual"), height = "300px")
            )
          )
        ),
        bslib::nav_panel(
          "Classificacao ABC (Pareto)",
          bslib::card(
            full_screen = TRUE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center flex-wrap gap-2",
              htmltools::div("Classificacao ABC por medicamento"),
              htmltools::div(
                class = "d-flex align-items-center gap-2",
                shiny::actionButton(
                  ns("abc_ant"),
                  label = NULL, icon = shiny::icon("chevron-left"),
                  class = "btn-sm btn-outline-secondary"
                ),
                htmltools::tags$span(
                  shiny::textOutput(ns("abc_paginacao"), inline = TRUE),
                  class = "abc-paginacao"
                ),
                shiny::actionButton(
                  ns("abc_prox"),
                  label = NULL, icon = shiny::icon("chevron-right"),
                  class = "btn-sm btn-outline-secondary"
                )
              )
            ),
            echarts4r::echarts4rOutput(ns("grafico_abc"), height = "520px"),
            bslib::card_footer(
              htmltools::div(
                class = "d-flex justify-content-center align-items-center gap-3 flex-wrap",
                htmltools::tags$strong("Legenda:"),
                htmltools::tags$span(
                  "Classe A (<=80%)",
                  style = sprintf("color:%s", ABC_COLORS[["A"]])
                ),
                htmltools::tags$span(
                  "Classe B (<=95%)",
                  style = sprintf("color:%s", ABC_COLORS[["B"]])
                ),
                htmltools::tags$span(
                  "Classe C (<=100%)",
                  style = sprintf("color:%s", ABC_COLORS[["C"]])
                )
              )
            )
          )
        ),
        bslib::nav_panel(
          "Base Completa",
          bslib::card(
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              htmltools::tags$span("Visualizacao dos dados filtrados", class = "fw-bold"),
              htmltools::div(
                class = "d-flex align-items-center gap-2",
                shiny::downloadButton(
                  ns("download_xlsx"), "Excel (.xlsx)",
                  class = "btn btn-sm btn-outline-primary"
                ),
                shiny::downloadButton(
                  ns("download_csv"), "CSV (.csv)",
                  class = "btn btn-sm btn-outline-primary"
                )
              )
            ),
            reactable::reactableOutput(ns("tabela_bruta"))
          )
        )
      )
    )
  )
}

mod_visao_geral_server <- function(id, con, meta) {
  shiny::moduleServer(id, function(input, output, session) {
    session_ns <- session$ns

    # Estado dos filtros efetivamente aplicados (default: base padrao, periodo cheio).
    state <- shiny::reactiveValues(
      base = BASE_PADRAO,
      datas = c(meta$datas$min, meta$datas$max),
      ufs = character(0),
      medicamentos = character(0)
    )

    filtros <- shiny::reactive({
      list(
        base = state$base, datas = state$datas,
        ufs = state$ufs, medicamentos = state$medicamentos
      )
    })

    # Medicamentos disponiveis dependem da fonte selecionada.
    shiny::observe({
      meds <- meta$meds$medicamento[meta$meds$base == input$base]
      shinyWidgets::updatePickerInput(
        session, "medicamentos",
        choices = meds,
        selected = intersect(input$medicamentos, meds)
      )
    }) |>
      shiny::bindEvent(input$base, ignoreInit = TRUE)

    shiny::observe({
      state$base <- validate_base(input$base)
      state$datas <- validate_date_range(input$datas, meta$datas)
      state$ufs <- validate_multiselect(input$ufs, meta$ufs)
      meds <- meta$meds$medicamento[meta$meds$base == input$base]
      state$medicamentos <- validate_multiselect(input$medicamentos, meds)
    }) |>
      shiny::bindEvent(input$aplicar, ignoreInit = TRUE)

    shiny::observe({
      shiny::updateSelectizeInput(session, "base", selected = BASE_PADRAO)
      shiny::updateDateRangeInput(session, "datas", start = meta$datas$min, end = meta$datas$max)
      shinyWidgets::updatePickerInput(session, "ufs", selected = character(0))
      shinyWidgets::updatePickerInput(session, "medicamentos", selected = character(0))
      state$base <- BASE_PADRAO
      state$datas <- c(meta$datas$min, meta$datas$max)
      state$ufs <- character(0)
      state$medicamentos <- character(0)
      shiny::showNotification("Filtros restaurados.", type = "message", duration = 3)
    }) |>
      shiny::bindEvent(input$limpar, ignoreInit = TRUE)

    # Base filtrada, materializada uma vez por conjunto de filtros (cacheada).
    dados <- shiny::reactive({
      f <- filtros()
      q <- build_query_compras(con, f)
      q <- dplyr::filter(q, !is.na(.data$valor))
      safe_collect(dplyr::select(
        q,
        "data", "estado", "catmat", "cnpj", "fornecedor", "medicamento",
        "apresentacao", "quantidade", "valor", "base"
      ))
    }) |>
      shiny::bindCache(filtros_cache_key(
        filtros()$base, filtros()$datas, filtros()$ufs, filtros()$medicamentos
      ))

    # ------- KPIs -------
    output$kpi_gasto <- shiny::renderText(
      format_brl(sum(dados()$valor, na.rm = TRUE), abbrev = TRUE)
    )
    output$kpi_itens <- shiny::renderText(format_number_br(sum(dados()$quantidade, na.rm = TRUE)))
    output$kpi_meds <- shiny::renderText(format_number_br(length(unique(dados()$medicamento))))
    output$kpi_compras <- shiny::renderText(format_number_br(nrow(dados())))

    # ------- Tabela agregada -------
    agregado <- shiny::reactive({
      df <- dados()
      shiny::req(nrow(df) > 0)
      df <- df[!is.na(df$quantidade) & df$quantidade > 0, , drop = FALSE]
      g <- dplyr::summarise(
        dplyr::group_by(
          df, .data$cnpj, .data$fornecedor, .data$catmat,
          .data$medicamento, .data$apresentacao
        ),
        compras = dplyr::n(),
        qtd_total = sum(.data$quantidade, na.rm = TRUE),
        valor_total = sum(.data$valor, na.rm = TRUE),
        preco_medio = sum(.data$valor, na.rm = TRUE) / sum(.data$quantidade, na.rm = TRUE),
        .groups = "drop"
      )
      dplyr::arrange(g, dplyr::desc(.data$valor_total))
    })

    output$tabela_agregada <- reactable::renderReactable({
      df <- agregado()
      reactable::reactable(
        df,
        columns = list(
          cnpj = reactable::colDef(name = "CNPJ", minWidth = 130),
          fornecedor = reactable::colDef(name = "Fornecedor", minWidth = 160),
          catmat = reactable::colDef(name = "CATMAT", minWidth = 90),
          medicamento = reactable::colDef(name = "Medicamento", minWidth = 160),
          apresentacao = reactable::colDef(name = "Apresentacao", minWidth = 150),
          compras = col_num("Nº compras"),
          qtd_total = col_num("Qtd. total"),
          valor_total = col_brl("Valor total"),
          preco_medio = col_brl("Preco medio")
        ),
        defaultPageSize = 10, searchable = TRUE, highlight = TRUE,
        striped = TRUE, resizable = TRUE, wrap = FALSE
      )
    })

    # ------- Top 5 -------
    output$grafico_top5 <- echarts4r::renderEcharts4r({
      df <- dados()
      shiny::req(nrow(df) > 0)
      top <- dplyr::summarise(
        dplyr::group_by(df, .data$medicamento),
        valor = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      top <- utils::head(dplyr::arrange(top, dplyr::desc(.data$valor)), 5)
      top <- dplyr::arrange(top, .data$valor) # menor -> maior (barra horizontal)
      chart <- echarts4r::e_charts(top, medicamento)
      chart <- echarts4r::e_bar(chart, valor, legend = FALSE, name = "Valor gasto")
      chart <- echarts4r::e_flip_coords(chart)
      chart <- echarts4r::e_color(chart, PALETTE$primary)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_grid(chart, left = 180)
    })

    # ------- Evolucao acumulada -------
    output$grafico_acumulado <- echarts4r::renderEcharts4r({
      df <- dados()
      shiny::req(nrow(df) > 0)
      meses <- as.numeric(input$periodo_acumulado)
      if (meses > 0) {
        corte <- max(df$data, na.rm = TRUE) - months(meses)
        df <- df[df$data >= corte, , drop = FALSE]
      }
      shiny::req(nrow(df) > 0)
      serie <- dplyr::summarise(
        dplyr::group_by(df, .data$data),
        valor_dia = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      serie <- dplyr::arrange(serie, .data$data)
      serie$acumulado <- cumsum(serie$valor_dia)
      chart <- echarts4r::e_charts(serie, data)
      chart <- echarts4r::e_area(chart, acumulado, name = "Gasto acumulado", symbol = "none")
      chart <- echarts4r::e_color(chart, PALETTE$primary)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_datazoom(chart, type = "slider")
    })

    # ------- Comparativo periodico -------
    consolidar <- function(unidade) {
      df <- dados()
      shiny::req(nrow(df) > 0)
      df$periodo <- lubridate::floor_date(df$data, unidade)
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$periodo),
        total = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      dplyr::arrange(g, .data$periodo)
    }

    output$grafico_trimestral <- echarts4r::renderEcharts4r({
      g <- consolidar("quarter")
      g$rotulo <- paste0(lubridate::quarter(g$periodo), "o Tri ", lubridate::year(g$periodo))
      chart <- echarts4r::e_charts(g, rotulo)
      chart <- echarts4r::e_bar(chart, total, legend = FALSE, name = "Total")
      chart <- echarts4r::e_color(chart, PALETTE$primary)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(rotate = 45))
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
    })

    output$grafico_mensal <- echarts4r::renderEcharts4r({
      g <- consolidar("month")
      chart <- echarts4r::e_charts(g, periodo)
      chart <- echarts4r::e_bar(chart, total, legend = FALSE, name = "Total")
      chart <- echarts4r::e_color(chart, PALETTE$primary_medium)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
    })

    output$grafico_anual <- echarts4r::renderEcharts4r({
      g <- consolidar("year")
      g$ano <- as.character(lubridate::year(g$periodo))
      chart <- echarts4r::e_charts(g, ano)
      chart <- echarts4r::e_bar(chart, total, legend = FALSE, name = "Total")
      chart <- echarts4r::e_color(chart, PALETTE$accent_green)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
    })

    # ------- Classificacao ABC (paginada) -------
    abc <- shiny::reactive({
      df <- dados()
      shiny::req(nrow(df) > 0)
      por_med <- dplyr::summarise(
        dplyr::group_by(df, .data$medicamento),
        valor = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      classificar_abc(as.data.frame(por_med), valor_col = "valor")
    })

    pag <- shiny::reactiveValues(pagina = 1L, por_pagina = 8L)
    shiny::observe({
      pag$pagina <- 1L
    }) |> shiny::bindEvent(abc())
    shiny::observe({
      if (pag$pagina > 1L) pag$pagina <- pag$pagina - 1L
    }) |> shiny::bindEvent(input$abc_ant)
    shiny::observe({
      total_pag <- max(1L, ceiling(nrow(abc()) / pag$por_pagina))
      if (pag$pagina < total_pag) pag$pagina <- pag$pagina + 1L
    }) |> shiny::bindEvent(input$abc_prox)

    output$abc_paginacao <- shiny::renderText({
      total_pag <- max(1L, ceiling(nrow(abc()) / pag$por_pagina))
      sprintf("Pagina %d de %d", pag$pagina, total_pag)
    })

    output$grafico_abc <- echarts4r::renderEcharts4r({
      df <- abc()
      shiny::req(nrow(df) > 0)
      ini <- (pag$pagina - 1L) * pag$por_pagina + 1L
      fim <- min(nrow(df), ini + pag$por_pagina - 1L)
      pagina <- df[ini:fim, , drop = FALSE]
      pagina <- dplyr::arrange(pagina, .data$valor) # menor -> maior de baixo p/ cima
      # Uma coluna por classe (so a classe do item recebe o valor) para colorir por classe.
      pagina$valor_A <- ifelse(pagina$classe == "A", pagina$valor, NA_real_)
      pagina$valor_B <- ifelse(pagina$classe == "B", pagina$valor, NA_real_)
      pagina$valor_C <- ifelse(pagina$classe == "C", pagina$valor, NA_real_)
      chart <- echarts4r::e_charts(pagina, medicamento)
      chart <- echarts4r::e_bar(chart, valor_A, name = "Classe A", stack = "abc")
      chart <- echarts4r::e_bar(chart, valor_B, name = "Classe B", stack = "abc")
      chart <- echarts4r::e_bar(chart, valor_C, name = "Classe C", stack = "abc")
      chart <- echarts4r::e_color(chart, c(ABC_COLORS[["A"]], ABC_COLORS[["B"]], ABC_COLORS[["C"]]))
      chart <- echarts4r::e_flip_coords(chart)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "item", valueFormatter = js_fmt_brl())
      chart <- echarts4r::e_legend(chart, bottom = 0)
      echarts4r::e_grid(chart, left = 220, bottom = 40)
    })

    # ------- Base completa + downloads -------
    output$tabela_bruta <- reactable::renderReactable({
      df <- dados()
      shiny::req(nrow(df) > 0)
      df$data <- format_date_br(df$data)
      reactable::reactable(
        df,
        columns = list(
          data = reactable::colDef(name = "Data"),
          estado = reactable::colDef(name = "UF", maxWidth = 70),
          catmat = reactable::colDef(name = "CATMAT"),
          cnpj = reactable::colDef(name = "CNPJ"),
          fornecedor = reactable::colDef(name = "Fornecedor"),
          medicamento = reactable::colDef(name = "Medicamento"),
          apresentacao = reactable::colDef(name = "Apresentacao"),
          quantidade = col_num("Quantidade"),
          valor = col_brl("Valor"),
          base = reactable::colDef(name = "Fonte", maxWidth = 80)
        ),
        defaultPageSize = 10, searchable = TRUE, highlight = TRUE,
        striped = TRUE, resizable = TRUE, wrap = FALSE
      )
    })

    output$download_csv <- shiny::downloadHandler(
      filename = function() sprintf("ceaf_1b_%s.csv", format(Sys.Date(), "%d-%m-%Y")),
      content = function(file) {
        df <- dados()
        df$data <- format_date_br(df$data)
        utils::write.csv2(df, file, row.names = FALSE, fileEncoding = "UTF-8")
      }
    )

    output$download_xlsx <- shiny::downloadHandler(
      filename = function() sprintf("ceaf_1b_%s.xlsx", format(Sys.Date(), "%d-%m-%Y")),
      content = function(file) {
        df <- dados()
        df$data <- format_date_br(df$data)
        writexl::write_xlsx(df, file)
      }
    )
  })
}
