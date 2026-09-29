# theme.R — tema bslib parametrizado pela paleta oficial (globals.R).
# Bootstrap 5 via sass. Fonte Arial (fallback autorizado pelo Manual de Defeso;
# sem Google Fonts por ser ambiente de intranet).

app_theme <- function() {
  theme <- bslib::bs_theme(
    version = 5,
    bg = PALETTE$bg,
    fg = PALETTE$text,
    primary = PALETTE$primary,
    secondary = PALETTE$neutral,
    success = PALETTE$accent_green,
    warning = PALETTE$accent_yellow,
    danger = PALETTE$negative,
    base_font = bslib::font_collection("Arial", "Helvetica", "sans-serif"),
    heading_font = bslib::font_collection("Arial", "Helvetica", "sans-serif"),
    "body-color" = PALETTE$text,
    "border-color" = PALETTE$border,
    "body-bg" = PALETTE$bg
  ) |>
    # Variaveis CSS custom expostas ao custom.scss para uso alem do bslib.
    bslib::bs_add_variables(
      "color-primary" = PALETTE$primary,
      "color-primary-dark" = PALETTE$primary_dark,
      "color-primary-medium" = PALETTE$primary_medium,
      "color-accent-green" = PALETTE$accent_green,
      "color-accent-yellow" = PALETTE$accent_yellow,
      "color-accent-orange" = PALETTE$accent_orange,
      "color-neutral" = PALETTE$neutral,
      "color-negative" = PALETTE$negative,
      "color-bg-soft" = PALETTE$bg_soft,
      "color-border" = PALETTE$border,
      .where = "declarations"
    )

  # Estilos custom alem do bslib, compilados a partir do SCSS.
  scss <- app_sys("www", "css", "custom.scss")
  if (file.exists(scss)) {
    theme <- bslib::bs_add_rules(theme, sass::sass_file(scss))
  }
  theme
}
