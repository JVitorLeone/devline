---
name: pr-abrir
description: Abre um pull request no Azure DevOps ou GitHub com conferência prévia (branch, destino, conflitos previstos, fatiamento, convenções, review local) e título e descrição padronizados a partir da demanda no Obsidian. Use quando o usuário pedir para abrir, criar ou preparar um PR, ou para gerar a descrição de um PR (também para atualizar a descrição de um PR existente com --atualizar).
argument-hint: "[--destino <branch>] [--rascunho] [--atualizar <número do PR>]"
---

# Esteira: abrir PR

Leia antes: `${CLAUDE_PLUGIN_ROOT}/references/principios.md`,
`${CLAUDE_PLUGIN_ROOT}/references/plataformas.md` e `${CLAUDE_PLUGIN_ROOT}/references/pasta-demanda.md`.

## 1. Contexto

- Perfil e configuração (sem perfil: `/esteira:setup`).
- Branch atual = origem. Demanda pela branch, se houver.
- Destino: `--destino`; senão a `base` do `estado.md`; senão perguntar entre `branches.destinos_comuns`.
  Usar exatamente a ref informada.

## 2. Conferência prévia

Rodar tudo e mostrar uma tabela única (✅ / ⚠️ / ❌). Itens ❌ bloqueiam até o usuário decidir.

| Item | Como | Bloqueia quando |
|---|---|---|
| Working tree | `git status --porcelain` (ignorar `seguranca.arquivos_locais_modificados`) | há mudança não commitada que parece fazer parte do trabalho |
| Branch publicada | `git rev-parse @{u}` e `git status -sb` | sem upstream ou com commits não enviados (push só sob comando) |
| Nome da branch | `branches.padrao_feature` e `work_item.regex_id` | fora do padrão (⚠️) |
| Atualização com o destino | `git fetch origin <destino>`; `git rev-list --count HEAD..origin/<destino>` | — (informativo) |
| Conflitos previstos | `git merge-tree --write-tree --name-only origin/<destino> HEAD` | lista conflitos (❌) |
| Fatiamento | arquivos de `git diff --name-only $(git merge-base origin/<destino> HEAD)` contra `fatiamento_pr` | grupo exclusivo misturado com outros arquivos (❌, propor a divisão) |
| Arquivos indevidos | regra `arquivo-proibido-no-pr` (`regras-base`) | qualquer ocorrência (❌) |
| Commits | `git log --format=%s%n%b origin/<destino>..HEAD` contra `convencoes.commit` e `atribuicao_ia` | atribuição proibida (❌); convenção (⚠️) |
| Review local | relatório em `reviews/` da demanda para o SHA atual | sem review: oferecer `/esteira:pr-revisar` agora; com `error` confirmado em aberto (❌) |
| Testes | evidência em `validacao.md` para o SHA atual | sem evidência: oferecer rodar `comandos.testes` (⚠️) |

Correções que reescrevem histórico (mudar mensagem de commit enviado, tirar arquivo de commit antigo)
exigem push forçado: só propor, explicando o impacto.

## 3. Título

Seguir `convencoes.titulo_pr` (ex.: `{tipo}({id}): {descricao}`):

- `tipo`: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`..., pelo conteúdo do diff e da demanda.
- `id`: do work item (nome da branch ou demanda).
- `descricao`: imperativo, minúsculo, sem ponto final, no idioma do perfil.

## 4. Descrição

Preencher `${CLAUDE_PLUGIN_ROOT}/templates/pr-descricao.md` com:

- **Contexto**: work item (link), título e objetivo, da demanda ou da fonte da US.
- **O que mudou**: por área funcional, a partir do diff e do `plan.md`. Não listar arquivos.
- **Decisões**: só as que o revisor precisa conhecer, de `decisoes.md` (nunca as revogadas).
- **Como testar** e **Evidências**: de `spec.md`/`validacao.md`; contagem de testes com ignorados.
- **Riscos e pendências**: o que ficou de fora ou não foi verificado. Nunca omitir.

Sem demanda: montar a partir do diff e dos commits, e perguntar o contexto em uma frase.

Contar os caracteres. Acima de `convencoes.limite_descricao_pr`: condensar (regras no comentário do
modelo) e contar de novo. Gravar título e descrição em arquivos `.md` UTF-8 no scratchpad e uma cópia em
`pr.md` da demanda.

## 5. Confirmar e criar

Mostrar: origem → destino, título, descrição completa, work items vinculados, rascunho ou não. Esperar o
"sim".

- Azure DevOps: `ado.ps1 -Acao pr-criar -Origem <origem> -Destino <destino> -ArquivoTitulo <t.md>
  -ArquivoConteudo <d.md> -WorkItens <ids> [-Rascunho] -LimiteDescricao <limite>`.
- GitHub: `gh pr create --base <destino> --head <origem> --title "<título>" --body-file <d.md> [--draft]`.

Depois: reler o PR (`-Acao pr` / `gh pr view`) e conferir título e início da descrição; mostrar o link em
Markdown. Escrita bloqueada pela sessão: entregar o comando pronto (ver `plataformas.md`).

## `--atualizar <pr>`

Mesmos passos 3 e 4 sobre o PR existente (lendo título e descrição atuais), mostrando o antes e o
depois; atualizar com `-Acao pr-descricao` após o "sim".

## Registro

Na demanda: `prs` e `fase: pr` no `estado.md`, linha no Histórico com o link, e o gate de criação com as
palavras do usuário.
