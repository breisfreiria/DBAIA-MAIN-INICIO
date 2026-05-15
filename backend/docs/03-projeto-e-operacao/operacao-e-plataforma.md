# Operação e plataforma (fase 2)

Este capítulo agrupa temas de **aprofundamento** que complementam o núcleo do handbook: transações, mensagens, integrações, segurança de APIs e **cultura** de operação. **Não** é pré-requisito da primeira leitura; aprofunde quando o serviço exigir. Bibliotecas: [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md).

## Dados e consistência

- **Transações:** agrupar operações que devem *commit* ou fazer *rollback* juntas. Conhecer o **nível de isolamento** do dialeto (PostgreSQL, MySQL, Oracle, conforme o seu produto) e o que isso implica em *race conditions* e *phantoms*.
- **Alembic:** migrações versionadas alinhadas a mudanças de modelo; planear *deploy* (expandir/contract) e *rollback* ou procedimento de mitigação se a migração falhar a meio.
- **Mensagens (*messaging*):** padrão **outbox** para publicar eventos de domínio de forma **confiável** (evitar “atualizou BD e esqueceu a fila”); relevante com **Kafka** (*aiokafka*) ou *brokers* aprovados. *Consistência eventual* exige *idempotência* no consumidor — liga a [APIs REST](../02-arquitetura/apis-rest-boas-praticas.md) e a [DDD](../02-arquitetura/ddd.md).

| Risco | Mitigação (alto nível) |
| ----- | ------------------------ |
| Duplicação de eventos | *Idempotency keys*, chaves de deduplicação, *consumer* reentrante |
| *Poison message* | *Dead letter queue* + alerta, não reprocessar infinito sem *cap* |

## Assíncrono e integrações

- **Celery** (ou a stack aprovada) para **trabalho em *background***; *broker* **Redis** ou **RabbitMQ** conforme o serviço e a ops.
- **httpx** para chamadas HTTP com **timeouts**, limites e tratamento de erro; em código *async*, não bloquear o *event loop* com chamadas síncronas sem *thread pool* explícita.
- **aiokafka** para consumo/produção *Kafka* alinhada ao padrão da plataforma.

**Evitar:** *retry* cego sem *backoff* e *jitter* — pode amplificar queda a jusante (*retry storm*).

## Segurança além de OAuth

- **OWASP API Security Top 10** (acesso indevido, *broken object level authorization*, injeção, exposição de dados a mais) como *checklist* em revisão de rota a rota, não só “temos OAuth”.
- **Pydantic** na borda valida *shape*; a **regra** de quem vê o quê continua no **domínio** e em **autorização** (ex.: *Casbin*) — [autenticacao-e-autorizacao.md](../02-arquitetura/autenticacao-e-autorizacao.md).
- *Scan* de dependências vulneráveis no CI — ver [dependencias-e-ferramentas.md](dependencias-e-ferramentas.md).

## Cultura de engenharia

- **Definition of Done:** testes, documentação mínima, observabilidade base (logs *structured*, métrica ou *trace* nos caminhos críticos) — a equipe alinha a lista.
- **Postmortems** *blameless:* foco em causas-raiz, linha do tempo, ação preventiva; não em “de quem foi a culpa”.
- **On-call** (se existir): *runbooks*, alertas **acionáveis** (não “CPU alta” sem contexto), rotação e *handover* documentado.

## Resumo

| Tema | Onde aprofundar no mapa |
| ---- | ------------------------ |
| SQL e migrações | SQLAlchemy, Alembic |
| Filas / *async* | Celery, *brokers* aprovados, *outbox* |
| Cliente HTTP | httpx |
| Observabilidade | OpenTelemetry, prometheus-client, structlog |

## Leitura anterior sugerida

- [Integrando fundamentos e arquitetura](../02-arquitetura/integrando-fundamentos-e-arquitetura.md)
- [CI, revisão e documentação](ci-revisao-documentacao.md)
