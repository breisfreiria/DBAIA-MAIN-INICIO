# Observabilidade e logging estruturado

Operar serviços em produção exige **visibilidade**: o que aconteceu, com que latência, e a que pedido ou traço pertence. Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md). Este capítulo distingue **logs estruturados** de **texto livre** e liga-se a **OpenTelemetry**, **prometheus-client** e **structlog** (ou `logging` padrão + JSON) conforme [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md).

## Logs estruturados vs não estruturados

### Não estruturado (a evitar como padrão)

```python
import logging

logging.info("Order 123 failed for user 456 with error timeout")
```

Problema: dificulta filtrar por campo, contar ocorrências ou correlacionar com *traces* — *parsers* frágeis com regex. Para depuração rápida *local* ainda se usa, mas **não** como formato principal em produção agregada.

### Estruturado (preferir)

```python
import structlog

log = structlog.get_logger()
log.info(
    "order_failed",
    order_id="123",
    user_id="456",
    error="timeout",
)
```

Com saída em **JSON** para *stdout*, sistemas de agregação indexam `order_id`, `error`, etc., sem *regex*.

### Benefício

- Consultas e alertas por campo (`error=timeout` e *threshold* de taxa de erro).
- Ligação a **OpenTelemetry** com `trace_id` / `span_id` no mesmo *payload* (ou *sidecar* que injeta o contexto).

## Campos mínimos recomendados

| Campo | Função |
| ----- | ------ |
| `timestamp` | Ordenação temporal (muitas vezes automático no coletor) |
| `level` | `INFO`, `WARNING`, `ERROR` |
| `service` / `service.name` | Identidade do serviço / instância |
| Evento / mensagem | Nome curto e estável (`order_confirmed` vs frase longa) |
| `trace_id` / `span_id` | Correlação com *tracing* distribuído |
| Contexto de negócio | IDs opacos; **não** PII em claro se a política de dados proíbe |

## O que **não** logar (ou redigir)

- **Segredos:** *Bearer* completo, passwords, chaves, *refresh tokens*.
- **PII** fora do necessário — minimizar, mascarar ou usar IDs internos, conforme DPO/segurança.
- **Corpo completo** de *requests* em `DEBUG` em produção (tamanho, custo, *compliance*).
- *Stacks* de erros de biblioteca com **dados** de clientes no meio — tratar e redigir antes de enviar a sistemas de terceiros.

| Mau exemplo | Melhor abordagem |
| ------------- | ----------------- |
| `log.info("token=%s", token)` | Só *prefixo* de token ou *hash* para *correlate* |
| *Dump* de `dict` do usuário | Campos explícitos permitidos por política (`user_id` opaco) |

## Métricas e tracing (visão de alto nível)

- **prometheus-client:** contadores, histogramas (latência), *gauges* — padrão **RED** (*rate*, *errors*, *duration*) para *endpoints* críticos.
- **OpenTelemetry:** *traces* distribuídos; propagar contexto em clientes **httpx** e consumidores de fila quando a plataforma estiver configurada.

Não logar tudo o que podia ser **métrica** (ex.: contar `order_created` em vez de *parse* de linhas de log).

## Onde logar na arquitetura

- **Borda:** *request id*, rota, status HTTP, duração — útil para suporte.
- **Casos de uso:** eventos de negócio relevantes (*order confirmed*), sem *stack* de domínio a vazar para o cliente da API.
- **Domínio:** com **parcimônia** — invariantes e erros inesperados; evitar *hot path* a encher *INFO*.

Os **testes** validam *comportamento* e contratos, **não** o texto exato do log, salvo requisito regulatório explícito — ver [testes](../01-fundamentos/testes.md).

## Leitura seguinte

- [CI, revisão e documentação](ci-revisao-documentacao.md)
- [Operação e plataforma (fase 2)](operacao-e-plataforma.md)
