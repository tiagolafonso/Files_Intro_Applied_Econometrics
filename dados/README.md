# Dados do livro

Esta pasta contém todos os dados usados nos exemplos e exercícios. Há dois tipos:

- **Dados reais**: macrodados oficiais do Eurostat e do Banco Mundial, descarregados pelo script [`R/descarregar_dados.R`](../R/descarregar_dados.R) e guardados aqui como cópia datada (*snapshot*). As datas do último download estão em `eurostat_data_download.txt` e `wdi_data_download.txt`.
- **Dados simulados**: microdados fictícios gerados pelo script [`R/gerar_dados.R`](../R/gerar_dados.R) com uma semente fixa. Foram calibrados para terem ordens de grandeza próximas das estatísticas oficiais portuguesas (INE, GEP/Quadros de Pessoal, Banco de Portugal), mas **não correspondem a pessoas, casas, bancos ou concelhos reais**. Como os parâmetros verdadeiros estão escritos no script, é possível comparar as estimativas com os valores verdadeiros.

O script [`R/validar_dados.R`](../R/validar_dados.R) confirma que cada conjunto tem as propriedades que os capítulos usam. Para refazer tudo, a partir da pasta do projeto:

```r
source("R/descarregar_dados.R")  # dados reais (precisa de ligação à internet)
source("R/gerar_dados.R")        # dados simulados
source("R/validar_dados.R")      # verificações
```

Todos os ficheiros `.csv` usam vírgula como separador, ponto como separador decimal e codificação UTF-8.

## Resumo

| Ficheiro | Tipo | n | Capítulos |
|---|---|---|---|
| `habitacao.csv` | Simulado | 600 | 1, 3, 4, 5, 6 |
| `salarios.csv` | Simulado | 2000 | 5, 6 |
| `salarios_capacidade.csv` | Simulado | 2000 | 5 (exercício) |
| `credito_habitacao.csv` | Simulado | 3000 | 7 |
| `macro_pt_trimestral.csv` | Real (Eurostat) | 124 | 5, 6 |
| `okun_pt.csv` | Real (Eurostat) | 30 | 3 |
| `exemplo_importacao.csv/.txt/.xlsx` | Real (Eurostat) | 10 | 1 |
| `wdi_cap01.csv`, `wdi_cap02.csv`, `wdi_co2_longo.csv` | Real (Banco Mundial) | — | 1, 2 |

---

## `habitacao.csv`: apartamentos à venda (simulado)

Apartamentos à venda numa área metropolitana fictícia, em 2019 e 2025. As seis zonas são genéricas e vão da mais central (Zona A) à mais periférica (Zona F). Os preços por m² foram calibrados com as estatísticas de preços da habitação do INE para uma grande área metropolitana.

| Variável | Descrição | Unidade |
|---|---|---|
| `id` | Identificador | — |
| `preco` | Preço pedido | milhares de € |
| `area` | Área útil | m² |
| `quartos` | Número de quartos (T0 = 0 … T5 = 5) | — |
| `casas_banho` | Número de casas de banho | — |
| `idade` | Idade do edifício | anos |
| `andar` | Andar (0 = rés-do-chão) | — |
| `elevador` | 1 se o prédio tem elevador | 0/1 |
| `garagem` | 1 se inclui lugar de garagem | 0/1 |
| `cert_energetico` | Certificado energético: A+, A, B, B-, C, D, E, F | — |
| `dist_centro` | Distância ao centro da cidade | km |
| `dist_autoestrada` | Distância ao acesso à autoestrada mais próximo | km |
| `dist_metro` | Distância à estação de metro ou comboio mais próxima | km |
| `zona` | Zona (Zona A … Zona F) | — |
| `ano` | Ano do anúncio (2019 ou 2025) | — |

Propriedades incluídas de propósito:

- elasticidade preço-área próxima de 0,8 no modelo log-log, mais alta nas zonas centrais (interação área × zona);
- efeito em **U invertido** da distância à autoestrada: perto há ruído, longe perde-se acessibilidade; o máximo está perto dos 3 km;
- **heterocedasticidade**: a variância do erro cresce com a área;
- **multicolinearidade** entre a área, o número de quartos e o número de casas de banho;
- prémios por zona e por certificado energético (variáveis *dummy* com várias categorias);
- subida dos preços de cerca de 70% entre 2019 e 2025.

## `salarios.csv`: trabalhadores por conta de outrem (simulado)

Trabalhadores por conta de outrem a tempo completo em 2025. O salário segue uma equação de Mincer em logaritmo. As médias e as proporções foram calibradas com o ganho médio mensal e a distribuição por escolaridade (INE, GEP/Quadros de Pessoal).

| Variável | Descrição | Unidade |
|---|---|---|
| `id` | Identificador (liga a `salarios_capacidade.csv`) | — |
| `salario` | Ganho mensal ilíquido | € |
| `educ` | Escolaridade: 4, 6, 9 (ensino básico), 12 (secundário), 15 (licenciatura), 17 (mestrado), 19 (doutoramento) | anos |
| `exper` | Experiência profissional | anos |
| `antiguidade` | Anos na empresa atual (≤ `exper`) | anos |
| `idade` | Idade | anos |
| `mulher` | 1 se é mulher | 0/1 |
| `casado` | 1 se é casado ou vive em união de facto | 0/1 |
| `filhos` | Número de filhos | — |
| `regiao` | Região NUTS II (versão de 2024) | — |
| `setor` | Setor de atividade (agrupamento de secções da CAE) | — |
| `contrato_permanente` | 1 se tem contrato sem termo | 0/1 |
| `teletrabalho` | 1 se trabalha em teletrabalho (total ou parcial) | 0/1 |
| `dim_empresa` | Dimensão da empresa: Micro, Pequena, Média, Grande | — |

Propriedades incluídas de propósito:

- retorno da educação próximo de 8% por ano;
- perfil côncavo da experiência (termo quadrático negativo);
- diferença salarial de género próxima de −12% para 12 anos de escolaridade, menor para quem tem mais escolaridade (interação `educ × mulher`);
- prémio salarial na Grande Lisboa;
- **heterocedasticidade**: a variância do erro cresce com a escolaridade;
- **piso no salário mínimo** (RMMG de 2025: 870 €): ninguém ganha menos, o que cria uma concentração de observações no valor mínimo (censura);
- uma **capacidade não observada**, correlacionada com a escolaridade, que fica em `salarios_capacidade.csv`.

## `salarios_capacidade.csv`: variável omitida (simulado)

| Variável | Descrição |
|---|---|
| `id` | Identificador (o mesmo de `salarios.csv`) |
| `capacidade` | Capacidade não observada, padronizada (média 0, desvio-padrão 1) |

Serve para o exercício de viés de variável omitida: num caso real, esta variável não estaria disponível. Para a usar, juntar os dois ficheiros com `merge(salarios, capacidade, by = "id")` ou `dplyr::left_join()`.

## `credito_habitacao.csv`: pedidos de crédito à habitação (simulado)

Pedidos de crédito à habitação num banco fictício em 2025. A probabilidade de aprovação segue um modelo logit e cai com a taxa de esforço e com o rácio LTV. Há saltos nos limites da recomendação macroprudencial do Banco de Portugal: DSTI até 50%, LTV até 90% para habitação própria permanente e 80% para outras finalidades, e prazo até 40 anos.

| Variável | Descrição | Unidade |
|---|---|---|
| `id` | Identificador | — |
| `aprovado` | 1 se o pedido foi aprovado | 0/1 |
| `rendimento` | Rendimento líquido mensal do agregado | € |
| `montante` | Montante pedido | milhares de € |
| `valor_imovel` | Valor de avaliação do imóvel | milhares de € |
| `ltv` | *Loan-to-value*: montante / valor do imóvel | % |
| `dsti` | *Debt service-to-income* (taxa de esforço): prestações mensais / rendimento | % |
| `prazo` | Prazo do empréstimo | anos |
| `taxa_juro` | Taxa de juro contratual | % |
| `tipo_taxa` | Tipo de taxa: Variável, Mista, Fixa | — |
| `idade` | Idade do proponente principal | anos |
| `contrato_permanente` | 1 se o proponente tem contrato sem termo | 0/1 |
| `casado` | 1 se é casado ou vive em união de facto | 0/1 |
| `dependentes` | Número de dependentes | — |
| `primeira_habitacao` | 1 se é para habitação própria permanente | 0/1 |
| `incumprimento_previo` | 1 se tem registo de incumprimento no Banco de Portugal | 0/1 |
| `regiao` | Região NUTS II (versão de 2024) | — |

A taxa de aprovação ronda os 83%, por isso as classes estão desequilibradas: é um bom exemplo para as curvas ROC e para a escolha do limiar. Nota: na recomendação do Banco de Portugal, a DSTI é calculada com um choque na taxa de juro. Aqui, para simplificar, é calculada com a taxa contratual.

## `macro_pt_trimestral.csv`: Portugal, contas nacionais trimestrais (real)

Fonte: Eurostat, tabela `namq_10_gdp`. Volumes encadeados em milhões de euros (referência 2020), corrigidos de sazonalidade e de efeitos de calendário. Período: 1995T1 a 2025T4.

| Variável | Descrição |
|---|---|
| `periodo` | Trimestre, por exemplo `2008T4` |
| `ano`, `trimestre` | Ano e trimestre (1 a 4) |
| `pib` | Produto interno bruto |
| `consumo_privado` | Consumo das famílias e das instituições sem fim lucrativo |
| `consumo_publico` | Consumo das administrações públicas |
| `fbcf` | Formação bruta de capital fixo |
| `procura_interna` | Consumo final + formação bruta de capital (aproximação: os volumes encadeados não são exatamente aditivos) |
| `exportacoes`, `importacoes` | Exportações e importações de bens e serviços |
| `deflator_pib`, `deflator_importacoes` | Deflatores (2020 = 100) |
| `preco_relativo` | 100 × deflator das importações / deflator do PIB |

Inclui as quebras da crise financeira (2008–09), do programa de assistência (2011–14) e da pandemia (2020).

## `okun_pt.csv`: Lei de Okun, Portugal (real)

Fontes: Eurostat, tabelas `nama_10_gdp` (crescimento do PIB em volume) e `lfsa_urgan` (taxa de desemprego, 15–74 anos, Inquérito ao Emprego). Período: 1996 a 2025.

| Variável | Descrição | Unidade |
|---|---|---|
| `ano` | Ano | — |
| `cresc_pib` | Taxa de crescimento do PIB real | % |
| `desemprego` | Taxa de desemprego | % |
| `var_desemprego` | Variação da taxa de desemprego face ao ano anterior | pontos percentuais |

## `exemplo_importacao.*`: exemplo de importação (real)

Fonte: Eurostat (`nama_10_gdp`, `prc_hicp_aind`, `lfsa_urgan`). Período: 2015 a 2024. O mesmo conjunto em três formatos, para os exemplos de importação do capítulo 1:

- `exemplo_importacao.csv`: Portugal, separador vírgula;
- `exemplo_importacao.txt`: Portugal, separador tabulação;
- `exemplo_importacao.xlsx`: duas folhas, `Portugal` e `Espanha`.

| Variável | Descrição | Unidade |
|---|---|---|
| `ano` | Ano | — |
| `crescimento_pib` | Taxa de crescimento do PIB real | % |
| `inflacao` | Taxa de variação média anual do IHPC | % |
| `desemprego` | Taxa de desemprego (15–74 anos) | % |

## `wdi_*.csv`: World Development Indicators (real)

Fonte: Banco Mundial, pacote `WDI`. Portugal, Espanha e França.

- `wdi_cap01.csv`: PIB per capita a preços constantes de 2015 (`NY.GDP.PCAP.KD`) e população (`SP.POP.TOTL`), 1990–2024.
- `wdi_cap02.csv`: PIB a preços constantes e correntes, deflator do PIB, exportações, importações, abertura comercial e população, 1960–2024.
- `wdi_co2_longo.csv`: PIB a preços constantes de 2015 e emissões de CO2 sem LULUCF (`EN.GHG.CO2.MT.CE.AR5`, Mt CO2e), 1990–2024, em **formato longo**, como no ficheiro exportado do DataBank. O indicador antigo de emissões (`EN.ATM.CO2E.KT`, em kt) foi descontinuado pelo Banco Mundial.
