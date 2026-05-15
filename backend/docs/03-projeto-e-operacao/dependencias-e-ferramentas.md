# Dependências e ferramentas

Dependências devem ser **reprodutíveis** e **governadas**: quem adiciona uma biblioteca deve saber o impacto em segurança, tamanho de imagem e manutenção. A referência da organização é [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md).

## uv e lockfile

- Declarar dependências de **produção** e **desenvolvimento** em **`pyproject.toml`** (`[project]` e `[tool.uv]` / *dependency-groups*, conforme o *layout* do projeto).
- Versionar **`uv.lock`** no Git — o mesmo *lock* em CI, em staging e na máquina do colega (salvo *override* consciente).

```bash
uv sync
uv run pytest
```

**Sem lock versionado** (só `pyproject` solto), duas pessoas podem instalar **versões diferentes** e “no CI passa, local falha”.

## Atualizações

- Ler **changelogs** em saltos major (FastAPI, SQLAlchemy, *drivers* de BD).
- **Dependabot**, Renovate ou equivalente da org para **CVEs** e atualizações de *patch* com *PRs* pequenos.
- Em serviços críticos, *pin* de versão major explícito até haver janela de teste.

| Abordagem | Risco / benefício |
| --------- | ------------------ |
| Atualizar tudo de uma vez sem testes | Regressão difícil de isolar |
| PRs pequenos por *dependência* (Dependabot) | CI verde mais previsível |

## Evitar duplicação de capacidades

O mapa de bibliotecas costuma fixar, por exemplo, **um** cliente HTTP (**httpx**). Introduzir **outro** (`requests` + `aiohttp` + …) no mesmo serviço sem processo de exceção aumenta *surface* e confusão em revisão.

**Se precisar de exceção:** proposta curta (RFC interno) com motivo, impacto e plano de remoção do duplicado.

## Propor novas bibliotecas

Seguir a seção de **governança** no documento de bibliotecas: proposta, impacto em **segurança** e **operações**, licença, manutenção *upstream*; após aprovação, atualizar o **mapa**.

## Ferramentas de execução pontual (uvx)

**uvx** executa ferramentas sem instalação global — ideal para *linters* pontuais, *generators* e CLIs de migração.

```bash
uvx ruff check .
```

## Resumo

| Tema | Boa prática |
| ---- | ------------ |
| Reprodutibilidade | `uv.lock` no repositório |
| Segurança | Dependabot / revisão de CVE |
| Governação | Mapa aprovado + processo de exceção |
| Disciplina | Evitar duas bibliotecas para o mesmo fim |

## Leitura seguinte

- [Qualidade estática — Ruff e mypy](qualidade-estatica-ruff-mypy.md)
- [CI, revisão e documentação](ci-revisao-documentacao.md)
