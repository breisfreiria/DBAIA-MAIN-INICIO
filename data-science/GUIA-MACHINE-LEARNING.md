# Guia de Machine Learning — CCM Tecnologia

> Fonte: Constituição de Engenharia — https://www.notion.so/ped-ccm/Constitui-o-34c30363c1c480eebb66da48c28dcab5

---

## 1. Bibliotecas Autorizadas

Use **exclusivamente** as bibliotecas listadas abaixo. A introdução de dependências fora desta lista requer aprovação explícita.

| Área | Bibliotecas / ferramentas |
|---|---|
| Gerenciamento de pacotes | **uv** |
| Qualidade de código | **ruff** |
| Validação e configuração | **pydantic** v2, **pydantic-settings** |
| Manipulação de dados | **pandas**, **numpy** |
| Machine Learning | **scikit-learn** |
| Deep Learning | **torch** |
| Gradient Boosting | **xgboost**, **lightgbm** |
| Rastreabilidade de experimentos | **mlflow** |
| Análise exploratória | **ydata-profiling** |
| Visualização | **matplotlib**, **seaborn** |
| PostgreSQL | **psycopg** v3 |
| MySQL | **mysql-connector-python** v9 |
| Cloud AWS | **boto3** |
| Cloud OCI | **oci** |

---

## 2. Estrutura de Diretórios

```
project_root/
├── data/
│   ├── raw/            # Dados originais, imutáveis — nunca modificar
│   ├── processed/      # Dados após limpeza e feature engineering
│   └── external/       # Dados de fontes externas
├── notebooks/          # Exploratório apenas — nunca usar em produção
├── pipelines/          # Pipelines de pré-processamento e treinamento (scikit-learn Pipelines)
├── models/             # Definição, configuração e serialização de modelos
├── features/           # Lógica de feature engineering e seleção
├── evaluation/         # Métricas, relatórios e comparação de modelos
├── utils/              # Scripts utilitários generalizados (sem lógica de negócio de ML)
├── config/             # Configurações de experimentos e hiperparâmetros
└── train.py            # Ponto de entrada único para treinamento
```

### Regras por Módulo

- **`data/raw/`** — somente leitura. Transformações geram novos arquivos em `processed/`. Dados sensíveis (PII, financeiros) nunca versionados. Preferir Parquet para dados processados.
- **`notebooks/`** — descartáveis. Lógica validada deve ser refatorada para módulos Python. Sempre "Restart & Run All" antes de commitar.
- **`pipelines/`** — `fit` exclusivamente nos dados de treino.
- **`models/`** — configura e instancia modelos. Hiperparâmetros configuráveis via `config/`. Modelos treinados vão no MLflow.
- **`features/`** — transformadores customizados herdam de `BaseEstimator` + `TransformerMixin`, implementam `fit`, `transform` e `get_feature_names_out`.
- **`utils/`** — não importa `scikit-learn`, `xgboost` ou `torch`.
- **`config/`** — não contém segredos. Apenas hiperparâmetros e configurações.
- **`train.py`** — apenas orquestração. Se está complexo, a complexidade está no lugar errado.

---

## 3. Cuidados Essenciais

### Segurança

- Dados de treino nunca embutidos no código ou versionados.
- Zero credenciais hardcoded — tudo via `pydantic-settings`.
- Dados com PII anonimizados/pseudonimizados antes de experimentos.
- `uv audit` para checar vulnerabilidades regularmente.

### Data Leakage — O Erro Mais Crítico

- `fit` de transformadores **somente** nos dados de treino.
- Split treino/teste **antes** de qualquer transformação.
- Em validação cruzada, transformações ocorrem **dentro** de cada fold.
- Features derivadas de variáveis alvo (target leakage) devem ser identificadas e removidas.
- Para dados temporais: sempre split temporal, nunca aleatório.

### Avaliação e Validação

- **Baseline sempre primeiro** — o modelo final só é válido se superar o baseline em múltiplas métricas.
- **Nunca reportar apenas acurácia** em classificação.

| Tipo de problema | Métricas recomendadas |
|---|---|
| Classificação binária | AUC-ROC, Precision, Recall, F1, KS |
| Classificação multi-classe | Macro F1, Weighted F1, Confusion Matrix |
| Regressão | RMSE, MAE, R² |

- **Validação cruzada obrigatória:** `StratifiedKFold` para classificação, `TimeSeriesSplit` para séries temporais. Reportar média e desvio padrão entre folds.

### Prevenção de Overfitting

| Situação | Técnicas recomendadas |
|---|---|
| Dataset pequeno | Cross-validation, Data Augmentation |
| Muitas features, poucas amostras | Feature Selection, L1 Regularization |
| Modelo clássico | L1/L2 Regularization, Feature Selection |
| Rede neural — capacidade excessiva | Reduzir camadas/unidades, Dropout |
| Treino instável | Early Stopping |
| Qualquer situação | Hold-out + Cross-validation são sempre obrigatórios |

### Observabilidade — MLflow Obrigatório

Todo experimento em `mlflow.start_run()`. Obrigatório logar:

| Artefato | Como registrar |
|---|---|
| Hiperparâmetros | `mlflow.log_param` / `mlflow.log_params` |
| Métricas de avaliação | `mlflow.log_metric` |
| Modelo treinado | `mlflow.<framework>.log_model` |
| Relatório de EDA | `mlflow.log_artifact` |
| Importância de features | `mlflow.log_artifact` (CSV ou imagem) |
| Versão dos dados | `mlflow.log_param("data_version", ...)` |

Variáveis obrigatórias: `MLFLOW_TRACKING_URI`, `MLFLOW_EXPERIMENT_NAME`.

**Serialização:** via `mlflow.<framework>.log_model` — nunca `pickle` puro.

---

## 4. Checklist de Validação

### Bibliotecas
- [ ] Todas as dependências na lista autorizada
- [ ] Gerenciamento via `uv` — sem `pip install` direto
- [ ] `pydantic` v2 (sem APIs legadas)
- [ ] `psycopg` v3
- [ ] `mysql-connector-python` v9+
- [ ] Semente aleatória fixada em numpy, torch e demais frameworks
- [ ] Modelos PyTorch herdam de `torch.nn.Module`
- [ ] Inferência PyTorch usa `model.eval()` e `torch.no_grad()`
- [ ] XGBoost/LightGBM usam `early_stopping_rounds`

### Estrutura
- [ ] Estrutura canônica de diretórios seguida
- [ ] `data/raw/` somente leitura
- [ ] Dados processados em Parquet
- [ ] Notebooks com prefixo numérico e executados com "Restart & Run All"
- [ ] `utils/` não importa libs de ML

### Data Leakage e Qualidade
- [ ] `fit` apenas nos dados de treino
- [ ] Split antes de qualquer transformação
- [ ] Transformações dentro de cada fold na cross-validation
- [ ] Target leakage identificado e removido
- [ ] Dados temporais com split temporal

### Avaliação
- [ ] Baseline estabelecido e registrado
- [ ] Validação cruzada aplicada
- [ ] Resultados com média e desvio padrão entre folds
- [ ] Análise de erros executada

### Observabilidade
- [ ] Todo experimento em `mlflow.start_run()`
- [ ] Hiperparâmetros, métricas e modelo logados
- [ ] `MLFLOW_TRACKING_URI` e `MLFLOW_EXPERIMENT_NAME` configurados
- [ ] `logging` do Python em uso — sem `print()` em produção

### Testes
- [ ] Transformadores customizados testados
- [ ] Pipelines testados (`fit` não falha, `transform` produz schema esperado)
- [ ] Reprodutibilidade verificada (mesma semente + dados = mesmo resultado)
