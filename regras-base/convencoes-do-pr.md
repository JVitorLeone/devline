---
id: convencoes-do-pr
title: Branch, título e commits seguem as convenções do perfil
severity: warning
category: convencoes
glob: []
status: active
---

## Problema

O PR não segue as convenções declaradas no perfil do repositório.

## Como detectar

Comparar com o perfil (`branches.padrao_feature`, `work_item.regex_id`, `convencoes.*`):

- Nome da branch de origem fora de `padrao_feature` ou sem id de work item.
- Título fora de `convencoes.titulo_pr` / `convencoes.commit`.
- Mensagens de commit do PR (`git log --format=%s <base>..<origem>`) fora de `convencoes.commit`, exceto
  commits de merge.
- Se `convencoes.atribuicao_ia: proibida`: `Co-Authored-By` de IA, "Generated with", "Claude" ou similar
  em título, descrição ou corpo de commit (`git log --format=%B`). Neste caso a severidade é `error`.

## Não apontar quando

- O perfil não define a convenção em questão.
- Branch de integração ou hotfix com padrão próprio documentado no perfil.

## Padrão esperado

O definido no perfil. Para corrigir commits já enviados, propor ao usuário (reescrever histórico exige
push forçado e acordo).
