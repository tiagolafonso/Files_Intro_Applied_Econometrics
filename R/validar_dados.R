# =============================================================================
# Validar os dados do livro: confirma que cada conjunto tem as propriedades
# que os capítulos usam (heterocedasticidade, U invertido, multicolinearidade,
# taxa de aprovação, quebras estruturais, ...).
#
# Executar depois de R/gerar_dados.R e R/descarregar_dados.R:
#   source("R/validar_dados.R")
# Termina com erro se alguma verificação falhar.
# =============================================================================

suppressPackageStartupMessages({
  library(lmtest)
  library(car)
  library(strucchange)
})

resultados <- data.frame(conjunto = character(), verificacao = character(),
                         valor = character(), ok = logical())
verificar <- function(conjunto, verificacao, valor, ok) {
  resultados[nrow(resultados) + 1, ] <<- list(conjunto, verificacao,
                                              format(valor, digits = 3), ok)
}

# --- D1 habitacao ------------------------------------------------------------
h <- read.csv("dados/habitacao.csv")
h$zona <- factor(h$zona)
h$cert_energetico <- relevel(factor(h$cert_energetico), ref = "C")
h25 <- subset(h, ano == 2025)

verificar("D1", "n = 600", nrow(h), nrow(h) == 600)
pm2 <- median(1000 * h25$preco / h25$area)
verificar("D1", "Mediana €/m² em 2025 entre 2500 e 3500", pm2, pm2 > 2500 & pm2 < 3500)
m_ll <- lm(log(preco) ~ log(area), data = h25)
verificar("D1", "Elasticidade preço-área (log-log simples) entre 0,6 e 1,0",
          coef(m_ll)[2], coef(m_ll)[2] > 0.6 & coef(m_ll)[2] < 1.0)
m_u <- lm(log(preco) ~ log(area) + zona + factor(ano) + dist_autoestrada +
            I(dist_autoestrada^2), data = h)
b <- coef(m_u)
pico <- -b["dist_autoestrada"] / (2 * b["I(dist_autoestrada^2)"])
verificar("D1", "U invertido: termo quadrático negativo e significativo (p)",
          summary(m_u)$coef["I(dist_autoestrada^2)", 4],
          b["I(dist_autoestrada^2)"] < 0 & summary(m_u)$coef["I(dist_autoestrada^2)", 4] < 0.01)
verificar("D1", "Máximo do U invertido entre 2 e 4 km", pico, pico > 2 & pico < 4)
m_lin <- lm(preco ~ area + quartos + casas_banho, data = h25)
bp <- bptest(m_lin)$p.value
verificar("D1", "Heterocedasticidade no modelo em níveis (BP, p)", bp, bp < 0.01)
vifs <- vif(m_lin)
verificar("D1", "VIF da área > 5 (multicolinearidade)", vifs["area"], vifs["area"] > 5)
verificar("D1", "Correlação área-quartos > 0,85", cor(h$area, h$quartos),
          cor(h$area, h$quartos) > 0.85)
m_q <- lm(log(preco) ~ quartos, data = h25)
m_aq <- lm(log(preco) ~ log(area) + quartos, data = h25)
verificar("D1", "Quartos: positivo sozinho, negativo/insignificante com a área",
          coef(m_aq)["quartos"],
          coef(m_q)["quartos"] > 0 & (coef(m_aq)["quartos"] < 0 | summary(m_aq)$coef["quartos", 4] > 0.05))
m_int <- lm(log(preco) ~ log(area) * zona + factor(ano), data = h)
f_int <- anova(lm(log(preco) ~ log(area) + zona + factor(ano), data = h), m_int)[2, "Pr(>F)"]
verificar("D1", "Interação área × zona significativa (F, p)", f_int, f_int < 0.05)
d_ano <- coef(lm(log(preco) ~ log(area) + zona + factor(ano), data = h))["factor(ano)2025"]
verificar("D1", "Subida 2019-2025 entre 55% e 90%", 100 * (exp(d_ano) - 1),
          exp(d_ano) - 1 > 0.55 & exp(d_ano) - 1 < 0.90)

# --- D2 salarios -------------------------------------------------------------
s <- read.csv("dados/salarios.csv")
cap <- read.csv("dados/salarios_capacidade.csv")
s <- merge(s, cap, by = "id")

verificar("D2", "n = 2000", nrow(s), nrow(s) == 2000)
verificar("D2", "Salário médio entre 1500 e 1800 €", mean(s$salario),
          mean(s$salario) > 1500 & mean(s$salario) < 1800)
verificar("D2", "Salário mediano entre 1150 e 1450 €", median(s$salario),
          median(s$salario) > 1150 & median(s$salario) < 1450)
p_min <- mean(s$salario == 870)
verificar("D2", "Proporção no salário mínimo entre 8% e 25%", 100 * p_min,
          p_min > 0.08 & p_min < 0.25)
verificar("D2", "Antiguidade <= experiência", max(s$antiguidade - s$exper),
          all(s$antiguidade <= s$exper))
m_m <- lm(log(salario) ~ educ + exper + I(exper^2) + mulher, data = s)
verificar("D2", "Retorno da educação (Mincer) entre 6% e 10%", 100 * coef(m_m)["educ"],
          coef(m_m)["educ"] > 0.06 & coef(m_m)["educ"] < 0.10)
verificar("D2", "Termo quadrático da experiência negativo", coef(m_m)["I(exper^2)"],
          coef(m_m)["I(exper^2)"] < 0)
gap <- 100 * (exp(coef(m_m)["mulher"]) - 1)
verificar("D2", "Diferença salarial de género entre -16% e -8%", gap, gap > -16 & gap < -8)
m_cap <- lm(log(salario) ~ educ + exper + I(exper^2) + mulher + capacidade, data = s)
vies <- coef(m_m)["educ"] - coef(m_cap)["educ"]
verificar("D2", "Viés de variável omitida positivo na educação", vies, vies > 0.003)
verificar("D2", "Correlação educação-capacidade entre 0,3 e 0,6", cor(s$educ, s$capacidade),
          cor(s$educ, s$capacidade) > 0.3 & cor(s$educ, s$capacidade) < 0.6)
bp2 <- bptest(m_m)$p.value
verificar("D2", "Heterocedasticidade no modelo de Mincer (BP, p)", bp2, bp2 < 0.01)
m_i <- lm(log(salario) ~ educ * mulher + exper + I(exper^2), data = s)
verificar("D2", "Interação educ × mulher positiva (p < 0,10)",
          summary(m_i)$coef["educ:mulher", 4],
          coef(m_i)["educ:mulher"] > 0 & summary(m_i)$coef["educ:mulher", 4] < 0.10)
m_r <- lm(log(salario) ~ educ + exper + I(exper^2) + mulher + relevel(factor(regiao), "Norte"), data = s)
pr <- coef(m_r)["relevel(factor(regiao), \"Norte\")Grande Lisboa"]
verificar("D2", "Prémio da Grande Lisboa positivo", 100 * (exp(pr) - 1), pr > 0.08)

# --- D3 credito_habitacao ----------------------------------------------------
cr <- read.csv("dados/credito_habitacao.csv")
verificar("D3", "n = 3000", nrow(cr), nrow(cr) == 3000)
ta <- mean(cr$aprovado)
verificar("D3", "Taxa de aprovação entre 78% e 87%", 100 * ta, ta > 0.78 & ta < 0.87)
verificar("D3", "DSTI mediana entre 25% e 40%", median(cr$dsti),
          median(cr$dsti) > 25 & median(cr$dsti) < 40)
verificar("D3", "Pedidos com DSTI > 50% entre 5% e 20%", 100 * mean(cr$dsti > 50),
          mean(cr$dsti > 50) > 0.05 & mean(cr$dsti > 50) < 0.20)
verificar("D3", "Montante mediano entre 120 e 220 mil €", median(cr$montante),
          median(cr$montante) > 120 & median(cr$montante) < 220)
lg <- glm(aprovado ~ dsti + ltv + contrato_permanente + incumprimento_previo,
          family = binomial, data = cr)
verificar("D3", "Logit: DSTI e LTV negativos e significativos",
          max(summary(lg)$coef[c("dsti", "ltv"), 4]),
          all(coef(lg)[c("dsti", "ltv")] < 0) & max(summary(lg)$coef[c("dsti", "ltv"), 4]) < 0.01)
lg2 <- update(lg, . ~ . + I(dsti > 50))
verificar("D3", "Salto no limite DSTI de 50% (p)", summary(lg2)$coef["I(dsti > 50)TRUE", 4],
          summary(lg2)$coef["I(dsti > 50)TRUE", 4] < 0.05)

# --- D4 macro_pt_trimestral --------------------------------------------------
mq <- read.csv("dados/macro_pt_trimestral.csv")
verificar("D4", "124 trimestres (1995T1-2025T4)", nrow(mq), nrow(mq) == 124)
d <- with(mq, data.frame(dl_m = diff(log(importacoes)), dl_pi = diff(log(procura_interna)),
                         dl_x = diff(log(exportacoes))))
m4 <- lm(dl_m ~ dl_pi + dl_x, data = d)
verificar("D4", "Elasticidades positivas das importações", min(coef(m4)[-1]), all(coef(m4)[-1] > 0))
mn <- lm(log(importacoes) ~ log(procura_interna) + log(exportacoes), data = mq)
dw_n <- dwtest(mn)$p.value
verificar("D4", "Autocorrelação forte em níveis (DW, p)", dw_n, dw_n < 0.01)
ch <- sctest(log(importacoes) ~ log(procura_interna) + log(exportacoes), data = mq,
             type = "Chow", point = which(mq$periodo == "2008T4"))$p.value
verificar("D4", "Quebra estrutural em 2008 (Chow em níveis, p)", ch, ch < 0.05)

# --- D5 okun_pt --------------------------------------------------------------
ok <- read.csv("dados/okun_pt.csv")
verificar("D5", "30 anos (1996-2025)", nrow(ok), nrow(ok) == 30)
m5 <- lm(var_desemprego ~ cresc_pib, data = ok)
verificar("D5", "Coeficiente de Okun negativo e significativo",
          coef(m5)[2], coef(m5)[2] < 0 & summary(m5)$coef[2, 4] < 0.01)

# --- D6 e D7 -----------------------------------------------------------------
for (f in c("exemplo_importacao.csv", "exemplo_importacao.txt", "exemplo_importacao.xlsx",
            "wdi_cap01.csv", "wdi_cap02.csv", "wdi_co2_longo.csv"))
  verificar("D6/D7", paste("Existe", f), file.exists(file.path("dados", f)),
            file.exists(file.path("dados", f)))

# --- Resultado ---------------------------------------------------------------
print(resultados, right = FALSE, row.names = FALSE)
if (!all(resultados$ok)) stop(sum(!resultados$ok), " verificações falharam")
message("Todas as ", nrow(resultados), " verificações passaram.")
