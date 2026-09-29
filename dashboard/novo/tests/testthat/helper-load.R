# helper-load.R — carrega o codigo de R/ para os testes (sourced pelo testthat
# antes dos test-*.R). O app nao e um pacote, entao sourceamos manualmente.

.proj_root <- normalizePath(file.path(getwd(), "..", ".."))

local({
  r_dir <- file.path(.proj_root, "R")
  arquivos <- list.files(r_dir, pattern = "\\.R$", full.names = TRUE)
  globals <- file.path(r_dir, "globals.R")
  for (f in c(globals, setdiff(arquivos, globals))) {
    source(f, encoding = "UTF-8")
  }
})

# Metadados minimos para montar a UI sem tocar o banco (usado no smoke test).
fake_meta <- function() {
  list(
    bases = BASES,
    ufs = c("DF", "SP", "RS"),
    datas = list(min = as.Date("2019-01-01"), max = as.Date("2024-12-31")),
    meds = data.frame(
      base = c("LAI", "LAI"),
      medicamento = c("ADALIMUMABE", "ETANERCEPTE"),
      valor_total = c(1e6, 5e5),
      stringsAsFactors = FALSE
    ),
    geojson = NULL
  )
}
