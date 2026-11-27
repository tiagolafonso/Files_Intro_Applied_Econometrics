# =============================================================================
# Gerar os dados SIMULADOS usados no livro (pasta dados/).
#
#   D1  dados/habitacao.csv              apartamentos à venda (2019 e 2025)
#   D2  dados/salarios.csv               trabalhadores por conta de outrem
#       dados/salarios_capacidade.csv    variável não observada (exercício)
#   D3  dados/credito_habitacao.csv      pedidos de crédito à habitação
#
# ATENÇÃO: são dados fictícios. Foram simulados com uma semente fixa e
# calibrados para terem ordens de grandeza próximas das estatísticas oficiais
# portuguesas (INE, GEP/Quadros de Pessoal, Banco de Portugal). Não
# correspondem a pessoas, casas, bancos ou concelhos reais.
#
# Vantagem pedagógica: os parâmetros verdadeiros são conhecidos (estão
# escritos neste script), por isso é possível comparar as estimativas com
# os valores verdadeiros.
#
# Para gerar de novo:  source("R/gerar_dados.R")
# =============================================================================

dir.create("dados", showWarnings = FALSE)

# Limita um vetor ao intervalo [a, b]
limitar <- function(x, a, b) pmin(pmax(x, a), b)

# =============================================================================
# D1: habitacao.csv
# Apartamentos à venda numa área metropolitana fictícia, em 2019 e 2025.
# Seis zonas genéricas ("Zona A" a "Zona F"), da mais central à mais periférica.
# =============================================================================
set.seed(2025)
n1 <- 600
ano <- sample(c(2019, 2025), n1, replace = TRUE, prob = c(0.4, 0.6))
zona <- sample(LETTERS[1:6], n1, replace = TRUE,
               prob = c(0.12, 0.18, 0.22, 0.20, 0.16, 0.12))
z <- match(zona, LETTERS[1:6])                       # 1 = A ... 6 = F

# Preço de referência (€/m², 2025, apartamento de 90 m²) por zona
preco_m2_ref <- c(5200, 4200, 3400, 2800, 2300, 1900)[z]

# Distâncias (km)
dist_centro <- round(c(0.5, 2, 4, 7, 10, 15)[z] + runif(n1) * c(1.5, 3, 4, 5, 8, 10)[z], 1)
dist_metro  <- round(c(0.1, 0.2, 0.5, 1, 2, 4)[z] + runif(n1) * c(0.7, 1.3, 2.5, 4, 6, 8)[z], 1)
dist_autoestrada <- round(limitar(rgamma(n1, shape = 2.2, scale = 1.4), 0.1, 9), 1)

# Características da casa
area <- round(limitar(exp(rnorm(n1, log(c(80, 85, 90, 95, 100, 105)[z]), 0.33)), 30, 250))
quartos <- as.integer(limitar(round((area - 22) / 26 + rnorm(n1, 0, 0.3)), 0, 5))
casas_banho <- as.integer(limitar(round(0.5 + area / 65 + rnorm(n1, 0, 0.3)), 1, 4))
idade <- round(limitar(rgamma(n1, shape = 2.5, scale = c(24, 18, 14, 11, 9, 8)[z]), 0, 110))
andar <- as.integer(limitar(rpois(n1, 3), 0, 12))
elevador <- rbinom(n1, 1, plogis(-1 + 0.5 * andar - 0.03 * idade + 1.5 * (idade < 20)))
garagem  <- rbinom(n1, 1, plogis(-1.2 + 0.25 * z - 0.03 * idade + 0.8 * (idade < 20)))

# Certificado energético: depende sobretudo da idade do edifício
niveis_cert <- c("A+", "A", "B", "B-", "C", "D", "E", "F")
cert_num <- round(limitar(1 + idade / 9 + rnorm(n1, 0, 1), 1, 8))
cert_energetico <- niveis_cert[cert_num]
efeito_cert <- c(0.10, 0.08, 0.05, 0.03, 0, -0.03, -0.06, -0.08)[cert_num]

# Processo gerador (logaritmo do preço em milhares de euros)
elasticidade_area <- 0.8 + c(0.20, 0.10, 0, -0.05, -0.10, -0.15)[z]   # interação área × zona
sd_erro <- 0.10 * (area / 90)^0.6                              # heterocedasticidade

log_preco <- log(preco_m2_ref * 90 / 1000) +
  elasticidade_area * (log(area) - log(90)) -
  0.55 * (ano == 2019) +                       # 2025: cerca de +73% face a 2019
  0.04 * (casas_banho - 1) -
  0.02 * quartos +                             # dada a área, mais quartos = divisões menores
  -0.003 * idade +
  0.01 * andar + 0.05 * elevador + 0.08 * garagem +
  efeito_cert +
  0.10 * dist_autoestrada - 0.0167 * dist_autoestrada^2 +   # U invertido, máximo a 3 km
  -0.03 * dist_metro - 0.01 * (dist_centro - c(0.5, 2, 4, 7, 10, 15)[z]) +
  rnorm(n1, 0, sd_erro)

habitacao <- data.frame(
  id = seq_len(n1),
  preco = round(exp(log_preco), 1),
  area, quartos, casas_banho, idade, andar, elevador, garagem,
  cert_energetico, dist_centro, dist_autoestrada, dist_metro,
  zona = paste("Zona", zona), ano
)
habitacao <- habitacao[order(habitacao$ano, habitacao$zona), ]
habitacao$id <- seq_len(n1)
write.csv(habitacao, "dados/habitacao.csv", row.names = FALSE, fileEncoding = "UTF-8")

# =============================================================================
# D2: salarios.csv
# Trabalhadores por conta de outrem a tempo completo, ganho mensal ilíquido
# em euros (2025). Equação de Mincer em logaritmo.
# =============================================================================
set.seed(2026)
n2 <- 2000
rmmg <- 870                                            # RMMG em 2025 (€)

mulher <- rbinom(n2, 1, 0.49)
idade <- round(18 + 48 * rbeta(n2, 2, 2.2))
capacidade <- rnorm(n2)                                 # NÃO observada

# Escolaridade (anos): 4, 6, 9, 12, 15, 17, 19
lat_educ <- 0.6 * capacidade + 0.035 * (45 - idade) + 0.25 * mulher + rnorm(n2)
cortes <- quantile(lat_educ, cumsum(c(0.08, 0.09, 0.20, 0.33, 0.17, 0.12)))
educ <- c(4, 6, 9, 12, 15, 17, 19)[findInterval(lat_educ, cortes) + 1]

exper <- pmax(0, idade - pmax(educ + 6, 16) - rpois(n2, 1 + mulher))
antiguidade <- round(exper * rbeta(n2, 1.2, 2))
casado <- rbinom(n2, 1, plogis(-3 + 0.09 * idade))
filhos <- as.integer(limitar(rpois(n2, plogis(-4 + 0.12 * idade) * 2.2 + 0.3 * casado), 0, 4))

regioes <- c("Norte", "Centro", "Oeste e Vale do Tejo", "Grande Lisboa",
             "Península de Setúbal", "Alentejo", "Algarve", "Açores", "Madeira")
regiao <- sample(regioes, n2, replace = TRUE,
                 prob = c(0.34, 0.16, 0.08, 0.22, 0.07, 0.05, 0.04, 0.02, 0.02))
efeito_regiao <- c(0, -0.01, 0, 0.18, 0.04, -0.01, -0.03, -0.04, -0.03)[match(regiao, regioes)]

setores <- c("Indústria", "Construção", "Comércio", "Alojamento e restauração",
             "TIC e atividades financeiras", "Outros serviços")
p_setor <- cbind(0.24, 0.09, 0.21, 0.11, 0.02 + 0.012 * pmax(educ - 9, 0), 0.30)
setor <- setores[apply(p_setor, 1, \(p) sample(6, 1, prob = p))]
efeito_setor <- c(0, 0, -0.05, -0.12, 0.20, 0.02)[match(setor, setores)]

dimensoes <- c("Micro", "Pequena", "Média", "Grande")
dim_empresa <- sample(dimensoes, n2, replace = TRUE, prob = c(0.25, 0.25, 0.22, 0.28))
efeito_dim <- c(-0.10, -0.05, 0, 0.08)[match(dim_empresa, dimensoes)]

contrato_permanente <- rbinom(n2, 1, plogis(0.2 + 0.08 * exper + 0.05 * (educ - 9)))
teletrabalho <- rbinom(n2, 1, plogis(-5.5 + 0.25 * educ + 1.5 * (setor == setores[5])))

# Processo gerador
sd_erro <- 0.22 + 0.012 * (educ - 4)                   # heterocedasticidade
log_salario <- 5.95 +
  0.08 * educ + 0.030 * exper - 0.0005 * exper^2 + 0.004 * antiguidade +
  -0.34 * mulher + 0.018 * educ * mulher +            # diferença de género ≈ -12% com 12 anos
  0.04 * casado +
  0.10 * capacidade +                                  # variável omitida
  efeito_regiao + efeito_setor + efeito_dim +
  0.06 * contrato_permanente + 0.05 * teletrabalho +
  rnorm(n2, 0, sd_erro)

salario <- round(pmax(exp(log_salario), rmmg))         # piso no salário mínimo

salarios <- data.frame(
  id = seq_len(n2), salario, educ, exper, antiguidade, idade, mulher, casado,
  filhos, regiao, setor, contrato_permanente, teletrabalho, dim_empresa
)
write.csv(salarios, "dados/salarios.csv", row.names = FALSE, fileEncoding = "UTF-8")
write.csv(data.frame(id = seq_len(n2), capacidade = round(capacidade, 3)),
          "dados/salarios_capacidade.csv", row.names = FALSE, fileEncoding = "UTF-8")

# =============================================================================
# D3: credito_habitacao.csv
# Pedidos de crédito à habitação num banco fictício (2025).
# A aprovação depende da taxa de esforço (DSTI), do rácio entre o montante e
# o valor do imóvel (LTV) e do prazo, com saltos nos limites da recomendação
# macroprudencial do Banco de Portugal: DSTI até 50%, LTV até 90% (habitação
# própria permanente) ou 80% (outras finalidades), prazo até 40 anos.
# =============================================================================
set.seed(2027)
n3 <- 3000

idade <- round(limitar(20 + rgamma(n3, shape = 4, scale = 3.8), 20, 70))
casado <- rbinom(n3, 1, plogis(-2.2 + 0.07 * idade))
dependentes <- as.integer(limitar(rpois(n3, 0.3 + 0.6 * casado), 0, 4))
contrato_permanente <- rbinom(n3, 1, 0.82)
incumprimento_previo <- rbinom(n3, 1, 0.05)
primeira_habitacao <- rbinom(n3, 1, 0.75)
regiao <- sample(regioes, n3, replace = TRUE,
                 prob = c(0.32, 0.14, 0.08, 0.26, 0.08, 0.04, 0.04, 0.02, 0.02))

# Rendimento líquido mensal do agregado (€)
rendimento <- round(exp(rnorm(n3, log(1700) + 0.5 * casado + 0.01 * (idade - 35) +
                                  0.15 * contrato_permanente, 0.40)))

# Valor do imóvel (milhares de €): cerca de 8 vezes o rendimento anual
valor_imovel <- round(exp(log(rendimento * 12 / 1000 * 8) + rnorm(n3, 0, 0.30)), 1)

# LTV (%) e montante pedido (milhares de €)
ltv <- round(limitar(rnorm(n3, ifelse(primeira_habitacao == 1, 80, 68), 10), 30, 100), 1)
montante <- round(valor_imovel * ltv / 100, 1)

# Prazo (anos): mais curto para quem é mais velho
prazo <- round(limitar(rnorm(n3, 38 - 0.45 * pmax(idade - 30, 0), 4), 10, 45))

tipos_taxa <- c("Variável", "Mista", "Fixa")
tipo_taxa <- sample(tipos_taxa, n3, replace = TRUE, prob = c(0.35, 0.50, 0.15))
taxa_juro <- round(c(3.2, 3.0, 3.6)[match(tipo_taxa, tipos_taxa)] + rnorm(n3, 0, 0.25), 2)

# Taxa de esforço (DSTI, %): prestação deste crédito + outras dívidas
r <- taxa_juro / 1200
prestacao <- montante * 1000 * r / (1 - (1 + r)^(-prazo * 12))
outras_dividas <- rexp(n3, 1 / 120)
dsti <- round(100 * (prestacao + outras_dividas) / rendimento, 1)

# Probabilidade de aprovação (logit)
limite_ltv <- ifelse(primeira_habitacao == 1, 90, 80)
z_aprov <- 2.6 -
  0.07 * (dsti - 35) - 0.05 * (ltv - 75) +
  0.8 * contrato_permanente - 2.5 * incumprimento_previo +
  0.4 * primeira_habitacao + 0.5 * log(rendimento / 2500) -
  0.02 * (idade - 35) - 0.15 * dependentes +
  -1.8 * (dsti > 50) - 1.8 * (ltv > limite_ltv) - 1.2 * (prazo > 40)
aprovado <- rbinom(n3, 1, plogis(z_aprov))

credito <- data.frame(
  id = seq_len(n3), aprovado, rendimento, montante, valor_imovel, ltv, dsti,
  prazo, taxa_juro, tipo_taxa, idade, contrato_permanente, casado, dependentes,
  primeira_habitacao, incumprimento_previo, regiao
)
write.csv(credito, "dados/credito_habitacao.csv", row.names = FALSE, fileEncoding = "UTF-8")

message("Dados simulados gerados: habitacao (", n1, "), salarios (", n2,
        "), credito_habitacao (", n3, ")")
