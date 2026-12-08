# Formato das regras de review

Uma regra por arquivo `.md`, com frontmatter YAML. É o mesmo formato já usado em `docs/code-review/rules/`
de repositórios que adotaram esse padrão; campos extras são ignorados.

```markdown
---
id: business-class-test-coverage        # obrigatório, único, kebab-case
title: Métodos públicos novos têm teste # obrigatório
severity: warning                       # error | warning | info
category: tests                         # agrupa regras num mesmo lote de avaliação
glob: ["**/App.Core/**/*.cs"]           # arquivos a que a regra se aplica; [] = regra do PR inteiro
status: active                          # active | deprecated (deprecated é ignorada)
avaliacao: lote                         # lote (padrão) | inline
---

## Problema
## Por que importa
## Como detectar
## Não apontar quando
## Padrão esperado
```

## Campos

- **`glob`**: string ou lista. Sintaxe:
  - `**` qualquer sequência de pastas, `*` qualquer coisa sem `/`, `?` um caractere, `{a,b}` alternativas.
  - Padrão sem `/` casa com o nome do arquivo em qualquer pasta (`*.cs` = `**/*.cs`).
  - Comparação sem diferenciar maiúsculas e com `/` como separador.
  - `[]`, ausente ou vazio: regra **de PR** (nome da branch, título, commits, conjunto de arquivos). É
    avaliada pela sessão principal, não pelo lote.
- **`avaliacao: inline`**: a regra precisa de algo que o avaliador em lote não tem (lista de outros PRs,
  ferramenta, cofre, todos os arquivos do PR). A sessão principal avalia seguindo o corpo da regra.
  Regra de PR é sempre inline.
- **`severity`**:
  - `error`: bloqueia. Código entregue não pode violar.
  - `warning`: padrão recorrente que afeta correção ou manutenção.
  - `info`: sugestão.

## Seções do corpo

O avaliador lê o corpo inteiro. As seções que mais importam:

- **Como detectar**: o padrão concreto. Achado que bate exatamente aqui tem confiança alta.
- **Não apontar quando**: exceções. Achado que cai aqui não é reportado.

## Onde ficam

- Pastas listadas em `review.regras` do perfil (relativas à raiz do repositório).
- Se `review.regras_base: true`, também `${CLAUDE_PLUGIN_ROOT}/regras-base/` (regras genéricas do plugin).
  Regra do repositório com o mesmo `id` substitui a regra base.

## Filtragem

Quem decide quais arquivos casam com qual regra é o script, não o modelo:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/filtrar-regras.ps1" `
  -DirRegras "docs/code-review/rules","<outra pasta>" -ArquivoLista "<arquivo com um caminho por linha>"
```

Saída: JSON com `aplicaveis` (regra + arquivos que casam + modo de avaliação), `pr` (regras de PR),
`naoAplicaveis` (ids sem arquivo casando) e `invalidas` (arquivos sem frontmatter válido).
