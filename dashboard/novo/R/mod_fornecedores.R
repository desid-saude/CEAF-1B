# mod_fornecedores.R — Aba "Fornecedores > Perfil".
# Maiores fornecedores por valor e por quantidade, e medidas de preco por
# fornecedor, para um recorte de fonte/ano/medicamento/UF.

mod_fornecedores_ui <- function(id, meta) {
  ns <- shiny::NS(id)
  meds0 <- meta$meds$medicamento[meta$meds$base == BASE_PADRAO]

  bslib::page_sidebar(
    padding = 16,
    sidebar = bslib::sidebar(
      width = 320,
      title = htmltools::tags$span(class = "sidebar-title", "Parametros"),
      shiny::selectizeInput(
        ns("base"), "Fonte de Dados",
        choices = meta$bases, selected = BASE_PADRAO
      ),
      shiny::selectizeInput(ns("ano"), "Ano", choices = NULL),
      shiny::selectizeInput(
        ns("medicamento"), "Medicamento",
        choices = meds0, selected = meds0[1]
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
        bslib::card_header("Maiores fornecedores por valor (R$)"),
        echarts4r::echarts4rOutput(ns("grafico_valor"), height = "420px")
      ),
      bslib::card(
        bslib::card_header("Maiores fornecedores por quantidade"),
        echarts4r::echarts4rOutput(ns("grafico_qtd"), height = "420px")
      ),
      bslib::card(
        bslib::card_header("Medidas de preco por fornecedor"),
        reactable::reactableOutput(ns("tabela"))
      )
    )
  )
}

mod_fornecedores_server <- function(id, con, meta) {
  shiny::moduleServer(id, function(input, output, session) {
    shiny::observe({
      shiny::req(input$base)
      q <- build_query_compras(con, list(base = input$base))
      anos <- safe_collect(dplyr::distinct(dplyr::transmute(q, ano = lubridate::year(.data$data))))
      anos <- sort(unique(anos$ano), decreasing = TRUE)
      shiny::updateSelectizeInput(
        session, "ano",
        choices = anos, selected = selecao_valida(input$ano, as.character(anos))
      )
      meds <- meta$meds$medicamento[meta$meds$base == input$base]
      shiny::updateSelectizeInput(
        session, "medicamento",
        choices = meds, selected = selecao_valida(input$medicamento, meds)
      )
    }) |>
      shiny::bindEvent(input$base, ignoreInit = FALSE)

    dados <- shiny::reactive({
      shiny::req(input$base, input$ano, input$medicamento)
      q <- build_query_compras(con, list(
        base = input$base, medicamentos = input$medicamento,
        ano = validate_ano(input$ano), ufs = input$ufs, fornecedor_valido = TRUE
      ))
      q <- dplyr::filter(q, !is.na(.data$valor))
      df <- safe_collect(dplyr::select(q, "fornecedor", "valor", "quantidade"))
      shiny::req(nrow(df) > 0)
      df$preco_unit <- ifelse(
        !is.na(df$quantidade) & df$quantidade > 0,
        df$valor / df$quantidade, NA_real_
      )
      df
    }) |>
      shiny::bindCache(filtros_cache_key(input$base, input$ano, input$medicamento, input$ufs))

    output$grafico_valor <- echarts4r::renderEcharts4r({
      df <- dados()
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$fornecedor),
        valor = sum(.data$valor, na.rm = TRUE), .groups = "drop"
      )
      g <- utils::head(dplyr::arrange(g, dplyr::desc(.data$valor)), 10)
      g <- dplyr::arrange(g, .data$valor)
      chart <- echarts4r::e_charts(g, fornecedor)
      chart <- echarts4r::e_bar(chart, valor, legend = FALSE, name = "Valor total")
      chart <- echarts4r::e_flip_coords(chart)
      chart <- echarts4r::e_color(chart, PALETTE$primary)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(formatter = js_fmt_brl_axis()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_brl())
      echarts4r::e_grid(chart, left = 200)
    })

    output$grafico_qtd <- echarts4r::renderEcharts4r({
      df <- dados()
      g <- dplyr::summarise(
        dplyr::group_by(df, .data$fornecedor),
        qtd = sum(.data$quantidade, na.rm = TRUE), .groups = "drop"
      )
      g <- utils::head(dplyr::arrange(g, dplyr::desc(.data$qtd)), 10)
      g <- dplyr::arrange(g, .data$qtd)
      chart <- echarts4r::e_charts(g, fornecedor)
      chart <- echarts4r::e_bar(chart, qtd, legend = FALSE, name = "Quantidade total")
      chart <- echarts4r::e_flip_coords(chart)
      chart <- echarts4r::e_color(chart, PALETTE$accent_orange)
      chart <- echarts4r::e_x_axis(chart, axisLabel = list(formatter = js_fmt_number()))
      chart <- echarts4r::e_tooltip(chart, trigger = "axis", valueFormatter = js_fmt_number())
      echarts4r::e_grid(chart, left = 200)
    })

    output$tabela <- reactable::renderReactable({
      df <- dados()
      df <- df[!is.na(df$preco_unit) & is.finite(df$preco_unit), , drop = FALSE]
      shiny::req(nrow(df) > 0)
      tab <- dplyr::summarise(
        dplyr::group_by(df, .data$fornecedor),
        n = dplyr::n(),
        preco_medio = mean(.data$preco_unit, na.rm = TRUE),
        mediana = stats::median(.data$preco_unit, na.rm = TRUE),
        minimo = min(.data$preco_unit, na.rm = TRUE),
        maximo = max(.data$preco_unit, na.rm = TRUE),
        desvio = stats::sd(.data$preco_unit, na.rm = TRUE),
        .groups = "drop"
      )
      tab$cv <- ifelse(
        is.finite(tab$preco_medio) & tab$preco_medio != 0,
        tab$desvio / tab$preco_medio, NA_real_
      )
      tab <- dplyr::arrange(tab, .data$preco_medio)
      reactable::reactable(
        tab,
        columns = list(
          fornecedor = reactable::colDef(name = "Fornecedor", minWidth = 160),
          n = reactable::colDef(name = "Obs.", maxWidth = 80),
          preco_medio = col_brl("Preco medio"),
          mediana = col_brl("Mediana"),
          minimo = col_brl("Minimo"),
          maximo = col_brl("Maximo"),
          desvio = col_brl("Desvio padrao"),
          cv = col_num("Coef. variacao", digits = 2)
        ),
        defaultPageSize = 10, searchable = TRUE, highlight = TRUE, striped = TRUE, resizable = TRUE
      )
    })
  })
}
