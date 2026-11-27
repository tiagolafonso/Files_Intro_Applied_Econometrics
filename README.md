# Files_Intro_Applied_Econometrics

Dados e scripts do livro *Econometria Aplicada com R*.

## Estrutura

- [`dados/`](dados/): todos os conjuntos de dados usados nos exemplos e exercícios do livro, com o dicionário de dados em [`dados/README.md`](dados/README.md).
- [`R/`](R/): scripts que descarregam os dados reais (`descarregar_dados.R`), geram os dados simulados (`gerar_dados.R`) e verificam as suas propriedades (`validar_dados.R`).
- Ficheiros na raiz (`CSV.csv`, `EXCEL.xlsx`, `wdi_data.xlsx`, ...): ficheiros de exemplo da versão anterior do livro. O `wdi_data.xlsx` é usado no exemplo de importação a partir da web do capítulo 1.

Há dois tipos de dados:

- **Dados reais** (Eurostat e Banco Mundial), guardados como cópia datada para que os resultados do livro sejam reprodutíveis.
- **Dados simulados** de habitação, salários e crédito à habitação. São fictícios e **não correspondem a pessoas, casas ou bancos reais**.

## Ler os dados diretamente no R

Os ficheiros `.csv` podem ser lidos a partir do GitHub sem os descarregar, usando o endereço `raw.githubusercontent.com`:

```r
url <- "https://raw.githubusercontent.com/tiagolafonso/Files_Intro_Applied_Econometrics/main/dados/habitacao.csv"
habitacao <- read.csv(url)
```

Os ficheiros `.xlsx` têm de ser primeiro descarregados para um ficheiro temporário:

```r
library(readxl)
url <- "https://raw.githubusercontent.com/tiagolafonso/Files_Intro_Applied_Econometrics/main/dados/exemplo_importacao.xlsx"
tf <- tempfile(fileext = ".xlsx")
download.file(url, tf, mode = "wb")
excel <- read_xlsx(tf)
```
