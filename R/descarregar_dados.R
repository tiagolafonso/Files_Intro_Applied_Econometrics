# =============================================================================
# Descarregar os dados REAIS usados no livro e guardar cópias locais
# (snapshots) na pasta dados/.
#
#   D4  dados/macro_pt_trimestral.csv   Eurostat, contas nacionais trimestrais
#   D5  dados/okun_pt.csv               Eurostat, PIB e desemprego anuais
#   D6  dados/exemplo_importacao.*      Eurostat, PIB, inflação e desemprego
#   D7  dados/wdi_cap01.csv, dados/wdi_cap02.csv, dados/wdi_co2_longo.csv
#                                       Banco Mundial (WDI)
#
# Os capítulos leem estas cópias para que o livro seja reprodutível: o
# Eurostat e o Banco Mundial revêem os dados com frequência e os valores
# mudariam a cada renderização. Para atualizar, executar a partir da pasta
# do projeto:  source("R/descarregar_dados.R")
#
# Pacotes: eurostat, WDI, dplyr, tidyr, writexl
# =============================================================================

library(eurostat)
library(WDI)
library(dplyr)
library(tidyr)

dir.create("dados", showWarnings = FALSE)

# Função auxiliar: série do Eurostat em formato largo (uma coluna por item)
eurostat_largo <- function(id, filtros, nomes, tempo = "date") {
  get_eurostat(id, filters = filtros, time_format = tempo, cache = FALSE) |>
    select(na_item, time, values) |>
    mutate(na_item = nomes[na_item]) |>
    pivot_wider(names_from = na_item, values_from = values)
}

# -----------------------------------------------------------------------------
# D4: Portugal, contas nacionais trimestrais (1995T1-2025T4)
# Volumes encadeados (milhões de euros, referência 2020), dados corrigidos de
# sazonalidade e de efeitos de calendário (SCA).
# -----------------------------------------------------------------------------
itens <- c(B1GQ = "pib", P31_S14_S15 = "consumo_privado", P3_S13 = "consumo_publico",
           P3 = "consumo_final", P51G = "fbcf", P5G = "formacao_capital",
           P6 = "exportacoes", P7 = "importacoes")

vol <- eurostat_largo("namq_10_gdp",
                      list(geo = "PT", unit = "CLV20_MEUR", s_adj = "SCA",
                           na_item = names(itens)),
                      itens)

defl <- eurostat_largo("namq_10_gdp",
                       list(geo = "PT", unit = "PD20_EUR", s_adj = "SCA",
                            na_item = c("B1GQ", "P7")),
                       c(B1GQ = "deflator_pib", P7 = "deflator_importacoes"))

macro <- vol |>
  left_join(defl, by = "time") |>
  arrange(time) |>
  filter(time >= as.Date("1995-01-01"), time <= as.Date("2025-10-01")) |>
  mutate(ano = as.integer(format(time, "%Y")),
         trimestre = (as.integer(format(time, "%m")) - 1) %/% 3 + 1,
         periodo = paste0(ano, "T", trimestre),
         # Procura interna = consumo final + formação bruta de capital.
         # Aproximação: os volumes encadeados não são exatamente aditivos.
         procura_interna = consumo_final + formacao_capital,
         preco_relativo = 100 * deflator_importacoes / deflator_pib) |>
  select(periodo, ano, trimestre, pib, consumo_privado, consumo_publico, fbcf,
         procura_interna, exportacoes, importacoes, deflator_pib,
         deflator_importacoes, preco_relativo) |>
  mutate(across(pib:preco_relativo, \(v) round(v, 2)))

stopifnot(!anyNA(macro), nrow(macro) == 124)
write.csv(macro, "dados/macro_pt_trimestral.csv", row.names = FALSE, fileEncoding = "UTF-8")

# -----------------------------------------------------------------------------
# D5: Lei de Okun, Portugal (1996-2025)
# Crescimento do PIB real (% face ao ano anterior) e taxa de desemprego
# (15-74 anos, Inquérito ao Emprego).
# -----------------------------------------------------------------------------
pib_a <- get_eurostat("nama_10_gdp", time_format = "num", cache = FALSE,
                      filters = list(geo = "PT", unit = "CLV_PCH_PRE", na_item = "B1GQ")) |>
  select(ano = time, cresc_pib = values)

desemp_a <- get_eurostat("lfsa_urgan", time_format = "num", cache = FALSE,
                         filters = list(geo = "PT", sex = "T", citizen = "TOTAL",
                                        age = "Y15-74", unit = "PC")) |>
  select(ano = time, desemprego = values)

okun <- desemp_a |>
  left_join(pib_a, by = "ano") |>
  arrange(ano) |>
  mutate(var_desemprego = round(desemprego - lag(desemprego), 2)) |>
  filter(ano >= 1996, ano <= 2025) |>
  select(ano, cresc_pib, desemprego, var_desemprego)

stopifnot(!anyNA(okun), nrow(okun) == 30)
write.csv(okun, "dados/okun_pt.csv", row.names = FALSE, fileEncoding = "UTF-8")

# -----------------------------------------------------------------------------
# D6: ficheiros de exemplo de importação (cap. 1)
# Portugal e Espanha, 2015-2024: crescimento do PIB real, inflação (IHPC) e
# taxa de desemprego. O mesmo conjunto em .csv, .txt e .xlsx.
# -----------------------------------------------------------------------------
indicadores_pais <- function(pais) {
  pib <- get_eurostat("nama_10_gdp", time_format = "num", cache = FALSE,
                      filters = list(geo = pais, unit = "CLV_PCH_PRE", na_item = "B1GQ")) |>
    select(ano = time, crescimento_pib = values)
  infl <- get_eurostat("prc_hicp_aind", time_format = "num", cache = FALSE,
                       filters = list(geo = pais, unit = "RCH_A_AVG", coicop = "CP00")) |>
    select(ano = time, inflacao = values)
  des <- get_eurostat("lfsa_urgan", time_format = "num", cache = FALSE,
                      filters = list(geo = pais, sex = "T", citizen = "TOTAL",
                                     age = "Y15-74", unit = "PC")) |>
    select(ano = time, desemprego = values)
  pib |> left_join(infl, by = "ano") |> left_join(des, by = "ano") |>
    filter(ano >= 2015, ano <= 2024) |> arrange(ano)
}

pt <- indicadores_pais("PT")
es <- indicadores_pais("ES")
stopifnot(nrow(pt) == 10, nrow(es) == 10, !anyNA(pt), !anyNA(es))

write.csv(pt, "dados/exemplo_importacao.csv", row.names = FALSE, fileEncoding = "UTF-8")
write.table(pt, "dados/exemplo_importacao.txt", sep = "\t", row.names = FALSE,
            quote = FALSE, fileEncoding = "UTF-8")
writexl::write_xlsx(list(Portugal = pt, Espanha = es), "dados/exemplo_importacao.xlsx")

writeLines(format(Sys.Date()), "dados/eurostat_data_download.txt")

# -----------------------------------------------------------------------------
# D7: World Development Indicators (caps. 1 e 2), Portugal, Espanha e França
# -----------------------------------------------------------------------------
# Capítulo 1: PIB per capita e população
wdi_cap1 <- WDI(country = c("PT", "ES", "FR"),
                indicator = c("NY.GDP.PCAP.KD", "SP.POP.TOTL"),
                start = 1990, end = 2024)
write.csv(wdi_cap1, "dados/wdi_cap01.csv", row.names = FALSE)

# Capítulo 2: contas nacionais e população
wdi_cap2 <- WDI(country = c("PT", "ES", "FR"),
                indicator = c("NY.GDP.MKTP.KN", "NY.GDP.MKTP.CN", "NY.GDP.DEFL.ZS",
                              "NE.EXP.GNFS.KN", "NE.IMP.GNFS.KN",
                              "NE.TRD.GNFS.ZS", "SP.POP.TOTL"),
                start = 1960, end = 2024)
write.csv(wdi_cap2, "dados/wdi_cap02.csv", row.names = FALSE)

# Capítulo 2: PIB e emissões de CO2 em formato LONGO, como no ficheiro
# exportado do DataBank do Banco Mundial (uma linha por país, ano e indicador).
# O indicador antigo de CO2 (EN.ATM.CO2E.KT) foi descontinuado; o atual é
# EN.GHG.CO2.MT.CE.AR5 (milhões de toneladas de CO2 equivalente, sem LULUCF).
series <- c("NY.GDP.MKTP.KD"       = "GDP (constant 2015 US$)",
            "EN.GHG.CO2.MT.CE.AR5" = "CO2 emissions excluding LULUCF (Mt CO2e)")
co2 <- WDI(country = c("PT", "ES", "FR"), indicator = names(series),
           start = 1990, end = 2024) |>
  pivot_longer(all_of(names(series)), names_to = "Series_Code", values_to = "Value") |>
  transmute(Country_Name = country, Country_Code = iso3c,
            Series_Name = unname(series[Series_Code]), Series_Code,
            year = paste0(year, " [YR", year, "]"), Value) |>
  arrange(Country_Name, Series_Code, year)
write.csv(co2, "dados/wdi_co2_longo.csv", row.names = FALSE)

writeLines(format(Sys.Date()), "dados/wdi_data_download.txt")

message("Dados reais descarregados em ", Sys.Date())
