---
name: pr-revisar
description: Revisa um pull request (Azure DevOps ou GitHub) ou a branch atual contra as regras de review do repositório, com avaliação em lote por subagentes, verificação adversarial dos achados contra o código real e postagem no PR só com confirmação. Use quando o usuário pedir para revisar um PR, fazer code review, "rodar o review" antes de abrir PR, ou conferir uma branch contra as regras do projeto.
argument-hint: "[número do PR] [--sem-postar] [--destino <branch>]"
---

# Esteira: revisar PR

Leia antes: `${CLAUDE_PLUGIN_ROOT}/references/principios.md`,
`${CLAUDE_PLUGIN_ROOT}/references/formato-regras.md` e `${CLAUDE_PLUGIN_ROOT}/references/plataformas.md`.

Revisão é **somente leitura** no repositório: nada de checkout, stash, edição ou commit. A única escrita
possível é postar no PR, e só com confirmação.

## Modos

| Invocação | Alvo | Posta? |
|---|---|---|
| sem número | branch atual (`HEAD`) contra o destino | nunca |
| `<pr>` | PR na plataforma do perfil | após confirmação |
| `<pr> --sem-postar` | PR | nunca |

## 1. Contexto

1. Perfil do repositório e configuração do usuário (sem perfil: sugerir `/esteira:setup` e parar).
2. Pastas de regras: `review.regras` do perfil; se `review.regras_base: true`, incluir
   `${CLAUDE_PLUGIN_ROOT}/regras-base` **antes** delas (a regra do repositório vence em id repetido).
   Nenhuma pasta disponível: dizer isso e oferecer rodar só com as regras base.
3. Demanda: resolver pela branch (ver `references/pasta-demanda.md`). Se houver, o relatório será salvo
   em `reviews/` dela.

## 2. Diff

**Branch atual:** destino = `--destino`, senão o upstream da branch de base registrada no `estado.md`,
senão `branches.principal`; se houver mais de um destino plausível, perguntar. Estando na própria branch
de destino, parar: não há o que revisar.

**PR:** metadados pelo adaptador (Azure DevOps: `ado.ps1 -Acao pr`; GitHub: `gh pr view`). Mostrar
título, autor, origem → destino. Depois:

```bash
git fetch origin <origem> <destino>
base=$(git merge-base origin/<destino> origin/<origem>)
git diff --name-status "$base" origin/<origem>   # lista completa (guardar em arquivo no scratchpad)
```

Ref revisada = `origin/<origem>` (ou o SHA de `commitOrigem`). Conferir que o SHA local bate com o do
PR; se não bater, dizer qual foi revisado.

Excluir da avaliação arquivos removidos e binários (mas mantê-los na lista completa). Diff acima de
5000 linhas: avisar o tamanho e perguntar se segue.

## 3. Regras aplicáveis

Gravar os caminhos alterados (um por linha) num arquivo no scratchpad e rodar:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/filtrar-regras.ps1" `
  -DirRegras <pastas...> -ArquivoLista <arquivo> -Saida <scratchpad>/regras.json
```

O mapeamento regra → arquivos é o do script. Não recalcular glob de cabeça.

Separar:

- **Lote**: `aplicaveis` com `avaliacao: lote`.
- **Inline**: `pr` (regras sem glob) e `aplicaveis` com `avaliacao: inline`. Também vai para inline
  qualquer regra cujo corpo exija algo que o lote não tem (outros PRs, a lista inteira de arquivos para
  decidir, ferramentas, cofre, banco), mesmo sem o campo; nesse caso, sugerir ao usuário marcar
  `avaliacao: inline` na regra.

`invalidas` não vazio: listar no relatório (regra sem frontmatter válido não foi avaliada).

## 4. Avaliação em lote

Por `category`, montar uma mensagem com:

1. O texto completo de cada regra da categoria (ler o arquivo de `caminho`).
2. Para cada regra, seus arquivos e o diff de cada um (`git diff -U10 "$base" <ref> -- <arquivo>`).
3. A **lista completa** de arquivos alterados.
4. A raiz do repositório e a ref revisada.

Se a soma dos diffs de uma categoria passar de `review.limite_linhas_lote` (padrão 1500), fatiar por
arquivo em mais de um lote da mesma categoria.

Disparar todos os lotes **na mesma resposta, em paralelo**, com `subagent_type: esteira:avaliador-regras`.

Cada resposta deve ser um array JSON. Tirar cerca de código ou prosa em volta antes de concluir que não
parseia. Lote que falhar ou não devolver array válido: a categoria fica `⚠ Não avaliada (erro no
agente)`; seguir com as demais.

## 5. Avaliação inline

Na sessão principal, para cada regra inline, seguir o corpo da regra com o que ela pede: metadados do
PR, `git log --format=%s%n%b "$base"..<ref>`, lista completa de arquivos, outros PRs ativos
(`prs-ativos`), perfil. Regra que dependa de fonte indisponível (cofre, serviço fora do ar): `⚠ Não
avaliada (<motivo>)`. Nunca concluir "passou" sem ter avaliado.

## 6. Verificação dos achados

Todo achado `error` ou `warning` passa pelo verificador antes de ser mostrado. Agrupar por arquivo em
lotes de até ~15 achados e disparar em paralelo, com `subagent_type: esteira:verificador-achados`, modo
`review`, informando a raiz do repositório, a ref revisada e a lista completa de arquivos.

- `confirmado`: mantém.
- `rebaixado`: mantém com a severidade sugerida e a observação.
- `descartado`: sai da lista de achados e entra na seção "Descartados na verificação" com o motivo.

Achados `info` não precisam de verificação, mas vão marcados como não verificados.

## 7. Relatório

```
Revisão de <PR #n "título" | branch X> · <origem> → <destino> · ref <sha curto>
<N> arquivos · <A> regras aplicáveis de <T> · <inline> avaliadas na sessão

ACHADOS (<e> error, <w> warning, <i> info)

[1] ❌ ERROR  <rule-id>  (confiança alta, confirmado)
    <arquivo>:<linha>
    <descrição>
    Sugestão: <sugestão>

[2] ⚠️ WARNING ...

DESCARTADOS NA VERIFICAÇÃO (<d>)
    <rule-id> <arquivo>:<linha>: <motivo>

NÃO AVALIADAS
    <categoria ou regra>: <motivo>
```

Ordem: severidade, arquivo, linha. Numeração contínua (é usada para escolher o que postar).

Se houver demanda, salvar o relatório em `reviews/<data>-<pr ou branch>.md` e registrar no `estado.md`
(Histórico e, se houver `error`, um item em Próximos passos).

## 8. Postagem (só modo PR)

Perguntar o que postar: `todos`, `1,3,5`, `skip 2`, `nao`.

Para cada achado escolhido:

1. Montar o texto pelo modelo `achado` de `${CLAUDE_PLUGIN_ROOT}/templates/comentarios-pr.md` e gravar
   em `.md` no scratchpad.
2. Azure DevOps: `ado.ps1 -Acao thread-novo -Pr <n> -Caminho <arquivo> -Linha <linha> -ArquivoConteudo
   <md> -EvitarDuplicado` (sem `-Caminho` quando `line` for nulo). GitHub: comentário de review na linha,
   ou comentário geral.
3. Falha individual não aborta as demais; juntar e mostrar no fim, oferecendo tentar de novo só as que
   falharam.

Se `review.postar_checklist: true`, postar também o modelo `checklist` como comentário geral (Azure
DevOps com `-Status closed`), depois dos achados.

Ao final: quantos postados, quantos falharam, quantos já existiam (`duplicado`) e o link do PR em
Markdown. Escrita bloqueada pela sessão: seguir "Quando a escrita é bloqueada" em `plataformas.md`.

## Não fazer

- Não aplicar correções: isso é `/esteira:pr-corrigir` (ou o usuário pede explicitamente depois).
- Não postar sem confirmação, nem votar/aprovar o PR.
- Não mencionar IA nos comentários se o perfil proíbe.
