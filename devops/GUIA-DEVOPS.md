# Guia de DevOps / Infraestrutura — CCM Tecnologia

> Fonte: Constituição de Engenharia — https://www.notion.so/ped-ccm/Constitui-o-34c30363c1c480eebb66da48c28dcab5

> **Destinatário:** Este documento define regras absolutas e inegociáveis para sistemas de IA que geram ou revisam artefatos de infraestrutura (Dockerfiles, docker-compose.yml, arquivos de configuração). A aplicação é tratada como **caixa preta**: não interfira em regras de negócio, arquitetura interna ou código de domínio — apenas na camada de infraestrutura.

---

## 1. Dockerfile

### Regras Obrigatórias

- **Proibido `FROM :latest`** — toda imagem base deve ter versão exata fixada (pinning).
- **Estágio final obrigatoriamente Distroless** (preferencial) ou alpine/slim. Imagens `ubuntu`, `debian`, `centos` são proibidas no estágio final.
- **`USER` não-root obrigatório** antes de `CMD`/`ENTRYPOINT`.
- **Multistage Build obrigatório** quando há etapa de compilação ou dependências de desenvolvimento.
- **Layer caching:** arquivos de manifesto de dependências (`package.json`, `requirements.txt`, `go.mod`, `pom.xml`) devem ser copiados e instalados em camada **anterior** à cópia do código-fonte.
- **`ENV TZ=America/Sao_Paulo`** obrigatório no estágio final.
- **`ENTRYPOINT` e `CMD` devem usar array JSON** (exec form) — shell form é proibida.

### Padrão de Dockerfile (Node.js — referência para outros runtimes)

```dockerfile
FROM node:20.11.1-alpine3.19 AS builder
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:20.11.1-alpine3.19 AS runtime
ENV NODE_ENV=production
ENV TZ=America/Sao_Paulo
WORKDIR /app
RUN addgroup --system --gid 1001 appgroup && \
    adduser --system --uid 1001 --ingroup appgroup --no-create-home appuser
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/node_modules ./node_modules
RUN chown -R appuser:appgroup /app
USER appuser
ENTRYPOINT ["node", "dist/main.js"]
```

### Versões de Imagem Recomendadas por Runtime

| Runtime | Tag fixada |
|---|---|
| Node.js | `node:20.11.1-alpine3.19` |
| Python | `python:3.12.3-slim-bookworm` |
| Go (distroless) | `gcr.io/distroless/base-debian12` (runtime) + `golang:1.22.2-alpine3.19` (build) |
| Java | `eclipse-temurin:21.0.3_9-jre-alpine` |
| .NET | `mcr.microsoft.com/dotnet/aspnet:8.0.4-alpine3.19` |

---

## 2. Resiliência

- **Stateless obrigatório:** proibido escrever estado no filesystem do container. Todo dado persistente vai em volume nomeado Docker.
- **Fail-Fast:** validar todas as variáveis de ambiente obrigatórias na inicialização. Se faltar alguma, encerrar com `exit code 1` e log JSON claro.
- **Logs exclusivamente em stdout/stderr, formato JSON**, com campos mínimos `level`, `timestamp`, `message`.

```javascript
// Exemplo de validação Fail-Fast (Node.js)
const REQUIRED = ['DATABASE_URL', 'JWT_SECRET', 'APP_PORT'];
for (const v of REQUIRED) {
  if (!process.env[v]) {
    console.error(JSON.stringify({ level: 'fatal', timestamp: new Date().toISOString(), message: `Missing env var: ${v}` }));
    process.exit(1);
  }
}
```

---

## 3. Segurança

- **Zero hardcode:** nenhuma credencial, token, senha ou string de conexão no código-fonte, Dockerfile ou docker-compose.yml.
- **`.env.example` obrigatório** com todas as variáveis documentadas e sem valores reais.
- **Proibido `--privileged` e `--network host`** em qualquer container.
- **`.gitignore` e `.dockerignore` obrigatórios**.

### .gitignore (mínimo)

```
.env
.env.*
!.env.example
*.pem
*.key
*.p12
data/
sqlite/
pgdata/
redis-data/
*.db
*.sqlite
node_modules/
trivy-report*.json
```

### .dockerignore (mínimo)

```
.env
.env.*
.git/
node_modules/
*.pem
*.key
data/
sqlite/
pgdata/
logs/
*.md
docker-compose*.yml
```

---

## 4. Orquestração (docker-compose.yml)

### Regras Obrigatórias

- **Todos os serviços** devem estar no `docker-compose.yml` — a aplicação deve ser self-contained.
- **`healthcheck` obrigatório** em todos os serviços.
- **`depends_on` com `condition: service_healthy`** — nunca depender de serviço sem healthcheck.
- **Volumes nomeados** para dados persistentes — nunca bind mount de diretório de dados.
- **Rede bridge dedicada** ao projeto — nunca usar a rede `default`.
- **`restart: unless-stopped`** em todos os serviços.
- Portas de bancos de dados e serviços internos **não devem ser expostas ao host**.

### Padrão de docker-compose.yml

```yaml
services:
  app:
    build:
      context: .
      dockerfile: Dockerfile
      target: runtime
    image: myapp:1.0.0
    container_name: myapp_app
    restart: unless-stopped
    ports:
      - "${APP_PORT:-3000}:3000"
    environment:
      - DATABASE_URL=${DATABASE_URL}
      - JWT_SECRET=${JWT_SECRET}
      - TZ=America/Sao_Paulo
    depends_on:
      db:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:3000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 15s
    networks:
      - app_network

  db:
    image: postgres:16.2-alpine3.19
    container_name: myapp_db
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${DB_USER}
      POSTGRES_PASSWORD: ${DB_PASSWORD}
      POSTGRES_DB: ${DB_NAME}
      TZ: America/Sao_Paulo
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${DB_USER} -d ${DB_NAME}"]
      interval: 10s
      timeout: 5s
      retries: 5
    networks:
      - app_network

volumes:
  postgres_data:
    driver: local

networks:
  app_network:
    driver: bridge
```

---

## 5. Lint de Infraestrutura

**Fluxo obrigatório:** `lint → build → scan (Trivy) → run`

Erros bloqueiam o prosseguimento.

### Hadolint (Dockerfile)

```bash
hadolint Dockerfile
# Via Docker:
docker run --rm -i hadolint/hadolint < Dockerfile
```

**Configuração obrigatória `.hadolint.yaml`:**

```yaml
failure-threshold: warning
format: tty
trustedRegistries:
  - docker.io
  - gcr.io
  - ghcr.io
  - mcr.microsoft.com
ignored:
  # Justificativa obrigatória para cada regra ignorada
```

| Código | Violação |
|---|---|
| `DL3006` / `DL3007` | `FROM` sem versão ou com `:latest` |
| `DL3008` / `DL3013` | `apt-get` / `pip` sem versão fixada |
| `DL3025` | `CMD` em shell form em vez de array JSON |
| `DL3026` | `FROM` de registry não confiável |
| `DL4006` | Pipe sem `set -o pipefail` |
| `SC2086` | Variável de shell sem aspas duplas |

### DCLint (docker-compose.yml)

```bash
dclint docker-compose.yml
# Via Docker:
docker run --rm -v "$(pwd)":/app zavoloklom/dclint docker-compose.yml
```

**Configuração obrigatória `.dclintrc`:**

```yaml
rules:
  service-image-require-explicit-tag: 2
  no-duplicate-exported-ports: 2
  require-quotes-in-ports: 1
  services-alphabetical-order: 0
  no-version-field: 0
exclude:
  - node_modules
  - .git
```

---

## 6. Varredura de Segurança (Trivy)

Toda imagem construída **deve ser varrida antes de ser usada**.

```bash
# Varredura padrão
trivy image --severity HIGH,CRITICAL --ignore-unfixed myapp:1.0.0

# Com saída JSON para auditoria
trivy image --severity HIGH,CRITICAL --ignore-unfixed --format json --output trivy-report.json myapp:1.0.0

# Com bloqueio automático
trivy image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 myapp:1.0.0
```

- Vulnerabilidades `CRITICAL` com `Fixed Version` disponível **devem ser corrigidas**.
- Vulnerabilidades aceitas vão em **`.trivyignore`** com comentário de justificativa e data.

```bash
# .trivyignore — toda entrada DEVE ter comentário com justificativa e data
# CVE-2023-XXXXX — sem patch disponível para alpine 3.19 em 2026-04-20.
CVE-2023-XXXXX
```

---

## 7. Higiene do Host Docker

Executar periodicamente para evitar esgotamento de disco:

```bash
docker system df                    # diagnóstico de uso de disco
docker builder prune --force        # limpa cache de build (seguro)
docker image prune --force          # remove imagens sem uso
docker compose down --rmi local     # remove containers e imagens do projeto
docker system prune                 # limpeza geral (não remove volumes)
docker system prune --volumes       # limpeza total — apaga dados de volumes órfãos
```

---

## 8. Estrutura Mínima Obrigatória de Projeto

```
.
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── .gitignore
├── .dockerignore
├── .hadolint.yaml
├── .dclintrc
├── .trivyignore        # somente se houver CVEs aceitos e justificados
└── README.md           # instruções de execução local
```

O `README.md` deve conter os comandos nativos Docker para execução local, sem Makefiles ou scripts de atalho.

---

## Checklist de Validação

### Dockerfile
- [ ] Nenhum `FROM` usa `:latest`
- [ ] Estágio final usa distroless, alpine ou slim
- [ ] `USER` não-root antes de `CMD`/`ENTRYPOINT`
- [ ] Multistage Build presente (se houver compilação)
- [ ] Dependências instaladas antes da cópia do código-fonte
- [ ] `ENV TZ=America/Sao_Paulo` presente
- [ ] `ENTRYPOINT`/`CMD` em array JSON

### Resiliência
- [ ] Nenhum dado persistente no filesystem do container
- [ ] Validação Fail-Fast de variáveis na inicialização
- [ ] Logs em stdout/stderr formato JSON

### Segurança
- [ ] Zero credenciais hardcoded
- [ ] `.env.example` gerado com todas as variáveis
- [ ] `.gitignore` e `.dockerignore` bloqueando segredos e dados locais
- [ ] Nenhum container com `privileged: true` ou `network_mode: host`

### Lint
- [ ] `hadolint Dockerfile` sem erros
- [ ] `dclint docker-compose.yml` sem erros
- [ ] `.hadolint.yaml` com `trustedRegistries` configurados
- [ ] `.dclintrc` com `service-image-require-explicit-tag: 2`
- [ ] Regras ignoradas têm justificativa em comentário

### Varredura (Trivy)
- [ ] Varredura executada após cada build
- [ ] Zero vulnerabilidades `CRITICAL` com fix disponível
- [ ] Vulnerabilidades aceitas documentadas no `.trivyignore`

### Orquestração
- [ ] Todos os serviços com `healthcheck`
- [ ] `depends_on` com `condition: service_healthy`
- [ ] Volumes nomeados para dados persistentes
- [ ] Rede bridge dedicada ao projeto
