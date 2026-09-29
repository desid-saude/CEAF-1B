# Repositorio PPM binario (rhel9) — Amazon Linux 2023 e compativel. Evita compilar
# arrow/duckdb do fonte (que estoura o timeout do renv). Deploy do template tambem
# e Amazon Linux 2023 (ver CLAUDE.md), entao vale em dev e prod. renv serve binario
# automaticamente de repo PPM. Definido antes de ativar o renv.
local({
  ppm <- "https://packagemanager.posit.co/cran/__linux__/rhel9/latest"
  options(
    repos = c(PPM = ppm),
    HTTPUserAgent = sprintf(
      "R/%s R (%s)",
      getRversion(),
      paste(getRversion(), R.version$platform, R.version$arch, R.version$os)
    )
  )
})

source("renv/activate.R")
