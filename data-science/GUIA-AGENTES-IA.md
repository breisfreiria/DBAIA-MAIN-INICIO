# Guia de Projetos de IA (Agentes LLM) — CCM Tecnologia

> Fonte: Constituição de Engenharia — https://www.notion.so/ped-ccm/Constitui-o-34c30363c1c480eebb66da48c28dcab5

---

## 1. Bibliotecas Autorizadas

Use **exclusivamente** as bibliotecas listadas abaixo. A introdução de dependências fora desta lista requer aprovação explícita.

| Área | Bibliotecas / ferramentas |
|---|---|
| Gerenciamento de pacotes | **uv** |
| Qualidade de código | **ruff** |
| Validação e configuração | **pydantic** v2, **pydantic-settings** |
| Framework de IA | **langchain**, **langgraph**, **langgraph-supervisor** |
| Persistência de estado | **langgraph-checkpoint**, **langgraph-checkpoint-postgres** |
| Rastreabilidade de IA | **langsmith** |
| Banco vetorial | **qdrant-client** |
| PostgreSQL | **psycopg** v3 |
| MySQL | **mysql-connector-python** v9 |
| Cloud AWS | **boto3** |
| Cloud OCI | **oci** |

---

## 2. Estrutura de Diretórios

```
project_root/
├── callbacks/          # Handlers de eventos — passivos, nunca alteram fluxo
├── graphs/             # StateGraphs compilados (um arquivo por grafo)
├── prompts/            # Todos os prompts (nenhum inline em nós ou tools)
├── states/             # Estados dos agentes (BaseModel Pydantic ou TypedDict)
├── tools/              # Ferramentas da IA (@tool com docstring e args_schema)
├── utils/              # Utilitários sem lógica de IA (não importa langgraph/langchain)
└── builder.py          # Ponto único de montagem e exposição do sistema
```

### Regras por Módulo

- **`callbacks/`** — handlers passivos que observam e registram, nunca alteram o fluxo.
- **`graphs/`** — um arquivo por grafo. Cada classe expõe um método `build()` ou `compile()`. Grafos aninhados também ficam aqui com nomenclatura clara.
- **`prompts/`** — nenhum prompt definido inline dentro de nós ou ferramentas. Versionar prompts como código.
- **`states/`** — todo campo do estado com tipo explícito e `Field(description=...)` quando necessário.
- **`tools/`** — uma ferramenta por arquivo ou agrupadas por domínio. Toda ferramenta valida inputs via Pydantic (`args_schema`). Docstring clara (é enviada ao modelo).
- **`utils/`** — não importa `langgraph` nem `langchain`.
- **`builder.py`** — único arquivo que um consumidor externo (API, CLI, teste) precisa importar. Apenas composição — sem definição de nós, prompts, estados ou ferramentas.

---

## 3. Cuidados Essenciais

### Segurança

**Prompt Injection:**
- Nunca interpolar input do usuário no system prompt.
- Todo conteúdo do usuário entra exclusivamente como `HumanMessage`.
- O system prompt é estático e versionado em `prompts/`.

**Escopo de Ferramentas:**
- Cada agente recebe apenas as ferramentas estritamente necessárias (menor privilégio).
- Composição de ferramentas por agente ocorre em `builder.py`.

**Execução de Código Gerado pelo Modelo:**
- Nunca executar código gerado pelo modelo sem sandboxing explícito e revisão humana.

**Credenciais:**
- Zero hardcoded. Tudo via `pydantic-settings`.

---

### Proteção de Dados e Guardrails

**Detecção e Sanitização de PII:**
- Implementar detecção automática de PII antes de enviar ao modelo (regex, NER ou biblioteca especializada).
- Criar pré-processador em `utils/guardrails.py`.
- Traces do LangSmith não devem conter PII — configurar redação automática.
- Logs não devem conter dados pessoais identificáveis — usar hashes ou IDs.

PII a detectar: CPF, RG, CNH, passaporte, e-mail, telefone, CEP, dados bancários, cartão de crédito.

**Human-in-the-Loop (HITL) para Decisões Críticas:**
- Usar `interrupt` do LangGraph para pausar antes de nós críticos.
- Registrar em `states/` campo explícito de aprovação: `pending_approval: bool`, `approved_by: str`.
- Usar `langgraph-checkpoint` para persistir estado pausado e retomar após aprovação.

Quando usar HITL:
- Transações financeiras ou alterações de dados irreversíveis
- Envio de comunicação externa (e-mails, mensagens, postagens públicas)
- Decisões que afetam privacidade ou segurança de usuários
- Ações em ambientes de produção ou sistemas críticos

**Guardrails de Conteúdo:**
- **Input Guardrails:** detectar prompt injection/jailbreak antes de processar.
- **Output Guardrails:** validar PII e conteúdo impróprio antes de retornar ao usuário.
- **Behavioral Guardrails:** impedir ações fora do escopo permitido do agente.
- Integrar guardrails como nós obrigatórios no grafo antes de nós de ação.
- Registrar todas as violações em logs estruturados para auditoria.

**Prevenção de Prompt Injection Avançada:**
- Delimitadores explícitos para separar instruções do sistema do input do usuário: `<user_input>`, `</user_input>`.
- Instrução no system prompt para ignorar tentativas de override.
- Rate limiting por usuário/sessão para inputs suspeitos.

---

### Controle de Fluxo

- **Condição de parada obrigatória:** todo grafo com ciclos deve ter `max_iterations` ou nó terminal explícito.
- **Nós de erro como estados:** falhas de tool call e erros de modelo representados como transições de estado, não exceções Python.
- **Recursion limit:** configurar `recursion_limit` explicitamente ao compilar o grafo em `builder.py`.

---

### Qualidade dos Outputs

- Respostas estruturadas via `with_structured_output(PydanticModel)` — nunca `json.loads()` em texto livre.
- Toda decisão que afeta fluxo deve ser campo explícito no estado, não inferência de texto livre.
- Definir comportamento de fallback para falhas de validação Pydantic.

---

### Custos e Performance

- **`max_tokens`** definido em **todas** as chamadas ao modelo.
- **Contexto crescente:** implementar summarização periódica ou janela deslizante — nunca acumular histórico ilimitado.
- **Prompt caching** ativo para system prompts estáticos e longos.

---

### Observabilidade

**Variáveis obrigatórias** (dev, staging e produção):

```bash
LANGCHAIN_TRACING_V2=true
LANGCHAIN_API_KEY=...
LANGCHAIN_PROJECT=...
```

- Callbacks em `callbacks/` registram nome da ferramenta, parâmetros de entrada e saída em JSON.
- Logs de modelo/tokens/decisões de agente separados dos logs gerais da aplicação.
- Desativar LangSmith deve ser uma decisão explícita e documentada.

---

### Testes

- **Evals como testes de comportamento:** construir conjunto de evals com casos de uso reais. Executar a cada mudança significativa de prompt ou grafo.
- **Testar casos de falha:** tool retornando erro, modelo fora do schema, input malformado, `max_iterations` atingido.
- **Regressão de prompts:** toda alteração em `prompts/` acompanhada de execução de evals e comparação antes/depois.
- **Testes adversariais:** prompt injection, jailbreak, exfiltração de dados, detecção e sanitização de PII, HITL bloqueando ações críticas.

---

## 4. Checklist de Validação

### Bibliotecas
- [ ] Todas as dependências na lista autorizada
- [ ] Gerenciamento via `uv` — sem `pip install` direto
- [ ] `pydantic` v2 (sem APIs legadas)
- [ ] `psycopg` v3
- [ ] `mysql-connector-python` v9+
- [ ] Uso de LangChain limitado a integrações de modelos e document loaders
- [ ] Buscas semânticas apenas no Qdrant — sem vetores em banco relacional

### Estrutura
- [ ] Estrutura canônica: `callbacks/`, `graphs/`, `prompts/`, `states/`, `tools/`, `utils/`, `builder.py`
- [ ] `callbacks/` contém apenas handlers passivos
- [ ] Todos os prompts em `prompts/` — nenhum inline em nós ou ferramentas
- [ ] Estados em `states/` com tipos explícitos
- [ ] Ferramentas com docstring clara e `args_schema` Pydantic
- [ ] `utils/` não importa `langgraph` nem `langchain`
- [ ] `builder.py` contém apenas composição

### Segurança
- [ ] System prompt estático — nenhum input do usuário interpolado
- [ ] Input do usuário entra exclusivamente como `HumanMessage`
- [ ] Cada agente com apenas as ferramentas necessárias
- [ ] Zero credenciais hardcoded
- [ ] Código gerado pelo modelo não executado sem sandbox e revisão humana

### Proteção de Dados e Guardrails
- [ ] PII detectada e sanitizada antes de enviar ao modelo
- [ ] Traces do LangSmith sem PII
- [ ] Logs sem dados pessoais identificáveis
- [ ] Ações críticas com `interrupt` HITL
- [ ] Estado com campo explícito de aprovação
- [ ] Input guardrails para prompt injection / jailbreak
- [ ] Output guardrails para PII e conteúdo impróprio
- [ ] Delimitadores explícitos entre instruções do sistema e input do usuário
- [ ] Violações de guardrails logadas para auditoria

### Controle de Fluxo
- [ ] Grafos com ciclos têm `max_iterations` ou nó terminal
- [ ] Falhas representadas como transições de estado
- [ ] `recursion_limit` configurado no `builder.py`

### Qualidade de Outputs
- [ ] `with_structured_output(PydanticModel)` para respostas estruturadas
- [ ] Decisões de fluxo são campos explícitos no estado
- [ ] Fallback definido para falhas de validação

### Custos e Performance
- [ ] `max_tokens` definido em todas as chamadas
- [ ] Estratégia de gerenciamento de contexto implementada
- [ ] Prompt caching ativo para system prompts estáticos

### Observabilidade
- [ ] `LANGCHAIN_TRACING_V2`, `LANGCHAIN_API_KEY`, `LANGCHAIN_PROJECT` configurados
- [ ] Callbacks registram nome, parâmetros e resultado de cada tool em JSON
- [ ] Logs de IA separados dos logs gerais

### Testes
- [ ] Conjunto de evals com casos de uso reais
- [ ] Evals executados a cada mudança de prompt ou grafo
- [ ] Testes cobrem falha de tool, modelo fora do schema, `max_iterations`
- [ ] Testes adversariais incluem prompt injection, jailbreak e PII
- [ ] HITL testado: ações críticas bloqueadas até aprovação
- [ ] Mudanças em `prompts/` acompanhadas de evals antes/depois
