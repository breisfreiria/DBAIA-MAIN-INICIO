# Constituição de P&D — CCM Tecnologia

Este pacote contém as diretrizes oficiais de desenvolvimento de software da CCM Tecnologia, organizadas por área técnica e prontas para uso em projetos com vibe coding (desenvolvimento assistido por IA).

---

## Como usar no Vibe Coding

Coloque o arquivo `CLAUDE.md` na **raiz do repositório** do projeto.

Ferramentas compatíveis que lêem automaticamente o arquivo:

*  **Claude Code** (`claude` no terminal)
*  **Cursor** (lê como regras do projeto)
*  **Windsurf** (lê como contexto do projeto)

A IA passará a seguir todas as convenções da organização: bibliotecas autorizadas, arquitetura de pastas, padrões de nomenclatura, regras de segurança, etc.

---

## Estrutura deste pacote

```
constituicao/
├── README.md                          ← Este arquivo
├── CLAUDE.md                          ← Contexto completo para IA (use na raiz do projeto)
│
├── frontend/
│   └── GUIA-FRONTEND.md               ← Boas práticas React/TypeScript
│
├── backend/
│   └── GUIA-BACKEND.md                ← Boas práticas Python/FastAPI
│
├── data-engineering/
│   └── GUIA-DATA-ENGINEERING.md       ← Boas práticas Airflow/Spark/Delta
│
├── devops/
│   └── GUIA-DEVOPS.md                 ← Boas práticas Docker/infraestrutura
│
└── data-science/
    ├── GUIA-MACHINE-LEARNING.md       ← Boas práticas projetos de ML
    └── GUIA-AGENTES-IA.md             ← Boas práticas projetos de agentes LLM
```

---

## Documentação completa no Notion

O conteúdo completo e sempre atualizado está disponível internamente em: https://www.notion.so/ped-ccm/Constitui-o-34c30363c1c480eebb66da48c28dcab5

---

## Caráter obrigatório

As diretrizes da Constituição são **obrigatórias** para todos os projetos novos. Projetos existentes devem ser migrados gradualmente conforme os itens forem tocados.

Dúvidas ou necessidades não cobertas? Contate o time de engenharia **antes** de adotar uma solução alternativa.