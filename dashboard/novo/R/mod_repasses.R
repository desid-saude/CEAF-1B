# mod_repasses.R — Aba "Comparativo entre Estados > Repasses Federais".
# Serie anual dos repasses (FNS), distribuicao por UF (ranking ou mapa) e
# relacao repasse/gasto por UF, cruzando com a base de compras (LAI/PNCP).

mod_repasses_ui <- function(id, meta) {
  ns <- shiny::NS(id)

  bslib::page_fillable(
    padding = 16,
    bslib::layout_columns(
      col_widths = bslib::breakpoints(sm = 12, lg = c(3, 9)),
      bslib::card(
        bslib::card_header("Parametros"),
        shiny::selectizeInput(
          ns("medicamento"), "Medicamento",
          choices = "Todos", selected = "Todos"
        ),
        shiny::selectizeInput(
          ns("apresentacao"), "Apresentacao",
          choices = "Todos", selected = "Todos"
        ),
        shiny::selectizeInput(ns("ano"), "Ano", choices = "Todos", selected = "Todos"),
        shinyWidgets::pickerInput(
          ns("ufs"), "Estados (UF)", choices = meta$ufs, multiple = TRUE,
          options = shinyWidgets::pickerOptions(
            actionsBox = TRUE, liveSearch = TRUE, noneSelectedText = "Todos"
          )
        )
      ),
      htmltools::tagList(
        bslib::card(
          bslib::card_header("Evolucao anual do repasse (R$)"),
          echarts4r::echarts4rOutput(ns("serie"), height = "320px")
        ),
        bslib::layout_columns(
          col_widths = bslib::breakpoints(sm = 12, lg = c(6, 6)),
          bslib::card(
            full_screen = TRUE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center flex-wrap gap-2",
              htmltools::div("Repasses por estado (UF)"),
              shiny::selectInput(
                ns("viz"),
                label = NULL,
                choices = c("Ranking" = "ranking", "Mapa" = "mapa"),
                selected = "ranking", width = "120px"
              )
            ),
            echarts4r::echarts4rOutput(ns("distribuicao"), height = "520px")
          ),
          bslib::card(
            full_screen = TRUE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center flex-wrap gap-2",
              htmltools::div("Repasse x gasto por estado (UF)"),
              shiny::selectInput(
                ns("base_gasto"),
                label = NULL, choices = BASES,
                selected = BASE_PADRAO, width = "110px"
              )
            ),
            echarts4r::echarts4rOutput(ns("repasse_gasto"), height = "520px")
          )
        )
      )
    )
  )
}

mod_repasses_server <- function(id, con, meta) {
  shiny::moduleServer(id, function(input, output, session) {
    tem_repasses <- has_repasses(con)

    # Cascata: medicamento -> apresentacao -> ano -> UFs.
    shiny::observe({
      shiny::req(tem_repasses)
      meds <- safe_collect(dplyr::summarise(
        dplyr::group_by(tbl_repasses(con), .data$medicamento),
        v = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      ))
      meds <- meds$medicamento[order(-meds$v)]
      shiny::updateSelectizeInput(
        session, "medicamento",
        choices = c("Todos", meds), selected = "Todos"
      )
    })

    shiny::observe({
      shiny::req(tem_repasses)
      q <- tbl_repasses(con)
      if (!is.null(input$medicamento) && input$medicamento != "Todos") {
        q <- dplyr::filter(q, .data$medicamento == !!input$medicamento)
      }
      apres <- safe_collect(dplyr::distinct(dplyr::select(q, "apresentacao")))
      shiny::updateSelectizeInput(
        session, "apresentacao",
        choices = c("Todos", sort(apres$apresentacao)), selected = "Todos"
      )
    }) |>
      shiny::bindEvent(input$medicamento, ignoreInit = FALSE)

    shiny::observe({
      shiny::req(tem_repasses)
      anos <- safe_collect(dplyr::distinct(dplyr::select(tbl_repasses(con), "ano")))
      shiny::updateSelectizeInput(
        session, "ano",
        choices = c("Todos", sort(anos$ano, decreasing = TRUE)), selected = "Todos"
      )
    })

    # Base de repasses filtrada.
    repasses <- shiny::reactive({
      shiny::req(tem_repasses)
      q <- tbl_repasses(con)
      if (!is.null(input$medicamento) && input$medicamento != "Todos") {
        q <- dplyr::filter(q, .data$medicamento == !!input$medicamento)
      }
      if (!is.null(input$apresentacao) && input$apresentacao != "Todos") {
        q <- dplyr::filter(q, .data$apresentacao == !!input$apresentacao)
      }
      if (!is.null(input$ano) && input$ano != "Todos") {
        q <- dplyr::filter(q, .data$ano == !!as.integer(input$ano))
      }
      if (length(input$ufs) > 0) q <- dplyr::filter(q, .data$estado %in% !!input$ufs)
      q <- dplyr::filter(q, !is.na(.data$valor), .data$valor > 0)
      safe_collect(dplyr::select(q, "ano", "estado", "valor"))
    }) |>
      shiny::bindCache(filtros_cache_key(
        input$medicamento, input$apresentacao, input$ano, input$ufs
      ))

    output$serie <- echarts4r::renderEcharts4r({
      df <- repasses()
      shiny::validate(shiny::need(nrow(df) > 0, "Sem dados de repasse para o recorte."))
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$ano),
        total = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      g <- dplyr::arrange(g, .data$ano)
      g$ano <- as.character(g$ano)
      chart <- echarts4r::e_charts(g, ano)
      chart <- echarts4r::e_line(chart, total, legend = FALSE, name = "Repasse", symbol = "circle")
      chart <- echarts4r::e_color(chart, PALETTE$primary)
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
    })

    por_uf <- shiny::reactive({
      df <- repasses()
      shiny::req(nrow(df) > 0)
      dplyr::summarise(
        dplyr::group_by(df, .data$estado),
        valor = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
    })

    output$distribuicao <- echarts4r::renderEcharts4r({
      g <- por_uf()
      shiny::validate(shiny::need(nrow(g) > 0, "Sem dados de repasse para o recorte."))
      if (identical(input$viz, "mapa")) {
        chart <- echarts_mapa_uf(
          data.frame(estado = g$estado, valor = g$valor), meta$geojson,
          valor_label = "Repasse", formatter = js_fmt_brl(), cor_alta = PALETTE$primary
        )
        shiny::validate(shiny::need(!is.null(chart), "Malha geografica indisponivel."))
        return(chart)
      }
      g <- dplyr::arrange(g, .data$valor)
      chart <- echarts4r::e_charts(g, estado)
      chart <- echarts4r::e_bar(chart, valor, legend = FALSE, name = "Repasse")
      chart <- echarts4r::e_flip_coords(chart)
      chart <- echarts4r::e_color(chart, PALETTE$primary)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_grid(chart, left = 60)
    })

    output$repasse_gasto <- echarts4r::renderEcharts4r({
      rep_uf <- por_uf()
      shiny::validate(shiny::need(nrow(rep_uf) > 0, "Sem dados de repasse para o recorte."))
      names(rep_uf)[names(rep_uf) == "valor"] <- "repasse"

      # Gasto por UF na base escolhida, aplicando os mesmos filtros (med/ano/uf).
      meds <- if (!is.null(input$medicamento) && input$medicamento != "Todos") {
        input$medicamento
      } else {
        character(0)
      }
      q <- build_query_compras(con, list(
        base = input$base_gasto, medicamentos = meds,
        ano = validate_ano(input$ano), ufs = input$ufs
      ))
      q <- dplyr::filter(q, !is.na(.data$valor))
      gasto <- safe_collect(dplyr::summarise(
        dplyr::group_by(q, .data$estado), gasto = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      ))
      gasto <- gasto[!is.na(gasto$gasto) & gasto$gasto > 0, , drop = FALSE]

      df <- dplyr::left_join(rep_uf, gasto, by = "estado")
      df$prop <- ifelse(!is.na(df$gasto) & df$gasto > 0, df$repasse / df$gasto, NA_real_)
      df <- df[!is.na(df$prop), , drop = FALSE]
      shiny::validate(shiny::need(
        nrow(df) > 0,
        "Sem dados de gasto (base selecionada) para cruzar com o repasse."
      ))
      df$prop_pct <- 100 * df$prop
      df <- dplyr::arrange(df, dplyr::desc(.data$prop_pct))
      chart <- echarts4r::e_charts(df, estado)
      chart <- echarts4r::e_bar(chart, prop_pct, legend = FALSE, name = "Repasse / gasto")
      chart <- echarts4r::e_color(chart, PALETTE$primary_medium)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(rotate = 45))
      chart <- echarts4r::e_y_axis(chart, axisLabel = list(formatter = js_fmt_pct()))
      echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_pct())
    })
  })
}
