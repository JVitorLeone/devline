# Plataformas de PR

As skills falam com a plataforma por um adaptador. A plataforma vem de `plataforma` no perfil e o
repositório, de `git remote get-url origin`.

## Azure DevOps: `scripts/ado.ps1`

Uma ação por chamada, saída em JSON. Rodar a partir da raiz do repositório (ou passar `-RemoteUrl`):

```powershell
$ado = "${CLAUDE_PLUGIN_ROOT}/scripts/ado.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File $ado -Acao <acao> [parâmetros] [-Saida arquivo.json]
```

| Ação | Parâmetros | Uso |
|---|---|---|
| `url` | — | Organização, projeto, repositório e URLs base |
| `eu` | — | Identidade dona do PAT (id e nome) |
| `pr` | `-Pr` | Metadados: título, autor, origem, destino, commits, work items, revisores, URL |
| `threads` | `-Pr` [`-IncluirSistema`] | Threads com arquivo, linha, status e comentários |
| `prs-ativos` | [`-Destino`] | PRs ativos (para colisão entre PRs) |
| `workitem` | `-Id` | Título, descrição, critérios de aceite (HTML), anexos |
| `thread-novo` | `-Pr -ArquivoConteudo` [`-Caminho -Linha -LinhaFim -Status -EvitarDuplicado`] | Comentário novo (geral ou no arquivo) |
| `thread-responder` | `-Pr -Thread -ArquivoConteudo` [`-Status -ComentariosEsperados`] | Resposta dentro da thread e, opcionalmente, troca de status |
| `thread-status` | `-Pr -Thread -Status` | `active`, `pending`, `fixed`, `wontFix`, `closed`, `byDesign` |
| `pr-criar` | `-Origem -Destino -ArquivoTitulo -ArquivoConteudo` [`-WorkItens -Rascunho -LimiteDescricao`] | Cria o PR |
| `pr-descricao` | `-Pr` [`-ArquivoConteudo`] [`-ArquivoTitulo`] | Atualiza descrição e/ou título |

### Regras de uso

- **Texto sempre por arquivo.** Gravar o comentário, a descrição ou o título num arquivo `.md` em UTF-8
  (no scratchpad da sessão) e passar o caminho. Nunca passar texto acentuado como argumento de linha de
  comando: o PowerShell 5.1 estraga.
- **PAT:** variável de ambiente cujo nome está em `credenciais.azure_devops_pat` da configuração do usuário
  (`-VarPat`, padrão `ADO_PAT`). Se faltar, o script devolve o comando `setx` para o usuário rodar. Escopos:
  Code (Read & Write), Pull Request Threads (Read & Write), Work Items (Read).
- **Antes de escrever, ler.** `thread-novo -EvitarDuplicado` e `thread-responder -ComentariosEsperados <n>`
  conferem por GET. Depois de escrever, reler (`threads`) para confirmar autor, status e texto.
- **Descrição de PR** tem limite de 4000 caracteres no Azure DevOps; o script recusa acima de
  `-LimiteDescricao`.
- **Links:** `url` do resultado vai para o usuário como link Markdown.

## GitHub: `gh`

Pré-requisito: `gh auth status` ok. Equivalências:

| Necessidade | Comando |
|---|---|
| Metadados do PR | `gh pr view <n> --json number,title,author,headRefName,baseRefName,headRefOid,body,url,state` |
| Comentários de review | `gh api repos/{owner}/{repo}/pulls/<n>/comments --paginate` |
| Threads e status resolvido | `gh api graphql` com `pullRequest.reviewThreads { isResolved, comments }` |
| Comentário geral | `gh pr comment <n> --body-file arquivo.md` |
| Comentário em linha | `gh api repos/{owner}/{repo}/pulls/<n>/comments -F body=@arquivo.md -f commit_id=<sha> -f path=<arq> -F line=<n> -f side=RIGHT` |
| Responder | `gh api repos/{owner}/{repo}/pulls/<n>/comments/<id>/replies -F body=@arquivo.md` |
| Resolver thread | `gh api graphql -f query='mutation { resolveReviewThread(input:{threadId:"<id>"}) { thread { isResolved } } }'` |
| Criar PR | `gh pr create --base <destino> --head <origem> --title "<t>" --body-file arquivo.md [--draft]` |
| PRs ativos | `gh pr list --state open --base <destino> --json number,title,headRefName,author` |

O GitHub não tem `wontFix`: responder com a justificativa e resolver a thread.

## Diff local para review

Para as duas plataformas, o conteúdo vem do git local, não da API:

```bash
git fetch origin <origem> <destino>
base=$(git merge-base origin/<destino> origin/<origem>)
git diff --name-status "$base" origin/<origem>
git diff -U10 "$base" origin/<origem> -- <arquivo>
git show origin/<origem>:<arquivo>         # arquivo inteiro na versão do PR
```

Para revisar a branch atual sem PR: `HEAD` no lugar de `origin/<origem>`.

## Quando a escrita é bloqueada

Se a sessão recusar a escrita (modo de permissão, classificador de escrita externa):

1. Não tentar de novo por outro caminho.
2. Mostrar ao usuário o comando exato (com os arquivos de conteúdo já gravados) para ele rodar no
   terminal dele.
3. Depois que ele rodar, conferir com uma leitura (`threads`, `pr`).

## Armadilhas conhecidas

- `git diff` contra a working tree pode mentir em arquivos com CRLF/LF misto; comparar commit com commit.
- Merge de `.resx`/XML pode "mesclar limpo" e gerar XML inválido; validar o arquivo depois do merge.
- `sed -i` no Git Bash tira o CRLF; preferir a ferramenta de edição.
