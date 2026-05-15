# Convenções de código nos exemplos deste handbook

A documentação do handbook é escrita em **português (PT-BR)**. Os **exemplos de código** (Python, *snippets* de configuração e mensagens **dentro** dos exemplos) seguem a convenção abaixo.

## Língua do código: inglês

- **Nomes** (`def`, `class`, variáveis, módulos em exemplos): **inglês** (`apply_discount`, `OrderRepository`, `max_discount_pct`).
- **Comentários e docstrings** dentro dos *blocos* de exemplo: **inglês**, salvo citação explícita de regra de negócio no texto narrativo.
- **Strings** em `raise`, mensagens de *log* e textos de exemplo: **inglês** — para o leitor internacional e para alinhar com a convenção comum de *codebase* e revisões.
- **Rotas, identificadores de evento, chaves** em exemplos JSON/HTTP: **inglês** (`/v1/orders`, `"title": "Invalid request"`).

O texto em português à volta do bloco (explicação, *trade-offs*) continua em PT-BR.

## O que *não* muda

- Títulos e parágrafos do handbook, tabelas e *links*.
- Nomes de ficheiros de documentação (ex.: `apis-rest-boas-praticas.md`).
- Citação de **APIs reais** (ex.: endpoint do IdP) como aparecem na documentação do fornecedor.

## Estrutura de pastas (inglês)

Ao organizar o repositório por **camadas** (*Clean Architecture*), use pastas e pacotes com nomes **em inglês** e consistentes, por exemplo:

- `domain/` — entidades, *value objects*, invariantes
- `application/` — casos de uso, *ports* (interfaces)
- `infrastructure/` — ORM, clientes HTTP, filas, *adapters*
- `web/` ou `api/` — FastAPI, *routers*, *middleware*, DTOs de borda

Detalhe em [iniciando-projeto.md](03-projeto-e-operacao/iniciando-projeto.md) e [Clean Architecture](02-arquitetura/clean-architecture.md).

## Leitura relacionada

- [Clean Code — nomes e funções](01-fundamentos/clean-code.md)
- [Iniciando um projeto](03-projeto-e-operacao/iniciando-projeto.md)
