---
name: pr-corrigir
description: Trata os comentários (threads) de revisão de um pull request no Azure DevOps ou GitHub - classifica cada um contra o código atual (pendente, já corrigido, falso positivo, precisa de decisão), corrige os reais, responde e muda o status com evidência; com --conferir, verifica se as threads marcadas como resolvidas foram mesmo corrigidas e reabre as que não foram. Use quando o usuário pedir para corrigir apontamentos do review, tratar comentários do PR, resolver threads, ou conferir se o que foi marcado como resolvido está corrigido.
argument-hint: "<número do PR> [--meus | --autor <nome> | --revisor <nome>] [--conferir]"
---

# Esteira: corrigir apontamentos do PR

Leia antes: `${CLAUDE_PLUGIN_ROOT}/references/principios.md` e
`${CLAUDE_PLUGIN_ROOT}/references/plataformas.md`.

## Filtros

| Filtro | Quais threads |
|---|---|
| (nenhum) | Todas as ativas/pendentes do PR |
| `--meus` | As ancoradas em linhas cuja autoria (`git blame` na ref do PR) é de `identidade.nome`, mais as que citam o usuário |
| `--autor <nome>` | Mesma lógica, para outra pessoa (útil em PR grande compartilhado) |
| `--revisor <nome>` | As abertas por esse revisor |

Threads sem arquivo (comentário geral) entram em todos os filtros, marcadas como gerais.

## 1. Coletar

1. Perfil e configuração (sem perfil: `/esteira:setup`).
2. Metadados do PR e threads (`ado.ps1 -Acao pr` e `-Acao threads`; GitHub: `gh pr view` e
   `reviewThreads` via GraphQL). Guardar o JSON no scratchpad.
3. `git fetch origin <origem>`. Ref de verificação = `origin/<origem>` (conferir com o SHA do PR).
4. Aplicar o filtro. Para blame:
   `git blame -L <linha>,<linha> --porcelain origin/<origem> -- <arquivo>` (o autor vem em `author`).
5. Separar por status: ativas/pendentes (a tratar) e `fixed`/`closed` (só no modo `--conferir`).
   `wontFix`/`byDesign` nunca são tratadas nem reabertas.

Mostrar a contagem: total, a tratar pelo filtro, por revisor e por arquivo.

## 2. Classificar

Para cada thread a tratar, a pergunta é: o problema ainda existe na ref atual?

Mandar para `subagent_type: esteira:verificador-achados`, modo `thread`, em lotes de até ~15 threads
agrupadas por arquivo, em paralelo. Passar: raiz do repositório, ref, lista completa de arquivos do PR e,
por thread, arquivo, linha, primeiro comentário (o pedido) e as respostas.

Vereditos possíveis: `pendente`, `ja-corrigido`, `falso-positivo`, `precisa-decisao`,
`nao-verificavel`. Conferir pessoalmente todo `falso-positivo` e todo `ja-corrigido` antes de usá-los:
são eles que viram resposta no PR.

## 3. Plano

Apresentar uma tabela e **esperar aprovação**:

```
#  Thread  Arquivo:linha            Revisor   Veredito        Ação proposta
1  79194   src/a.cs:22              Fulano    pendente        corrigir: <o que mudar>
2  79195   src/a.cs:49              Fulano    ja-corrigido    responder "já corrigido" + fixed
3  79201   src/b.js:10              Bot       falso-positivo  responder "mantido" + wontFix: <evidência>
4  79210   (geral)                  Ciclano   precisa-decisao perguntar: <pergunta>
```

O usuário pode mudar ações por número. Itens `precisa-decisao` ficam parados até ele decidir (se a
decisão for da PO, registrar a pergunta em `perguntas-po.md` da demanda).

## 4. Corrigir

Só depois do "sim":

1. **Checkout certo.** A branch de origem do PR precisa ser a atual. Se não for, perguntar: trocar o
   checkout (stash só dos arquivos de `seguranca.arquivos_locais_modificados`, sem abrir conteúdo) ou
   criar uma worktree. Nunca editar arquivos de outra branch no checkout atual.
2. `git pull --ff-only` para partir da ponta do PR.
3. Corrigir por arquivo, seguindo as regras do repositório (rodar `filtrar-regras.ps1` nos arquivos que
   vai tocar e ler as regras `error` aplicáveis antes de editar). Preservar codificação e quebra de linha
   dos arquivos.
4. Build e testes da área tocada (`comandos.*` do perfil). Informar aprovados, falhos e ignorados.
   Ignorado inesperado: dizer, não concluir que passou.
5. Mostrar o diff resumido. **Commit e push só sob comando**, com mensagem na convenção do perfil.

## 5. Responder no PR

Depois do push (a resposta cita o commit que o revisor consegue ver):

1. Montar cada resposta pelo modelo certo de `${CLAUDE_PLUGIN_ROOT}/templates/comentarios-pr.md`
   (`corrigido`, `ja-corrigido`, `mantido`) e gravar em `.md` no scratchpad.
2. Mostrar a lista de respostas com o status que cada thread vai receber e pedir confirmação.
3. Postar com `ado.ps1 -Acao thread-responder -Pr <n> -Thread <id> -ArquivoConteudo <md> -Status
   <fixed|wontFix> -ComentariosEsperados <n atual>`. Resultado `abortado`: a thread mudou desde a
   coleta; reler e mostrar ao usuário.
4. Reler as threads e conferir status e texto.

Escrita bloqueada pela sessão: entregar o script pronto (ver `plataformas.md`).

## Modo `--conferir`

Para cada thread `fixed`/`closed` com arquivo e sem o marcador "Correção confirmada no código" na última
resposta:

1. Verificador em modo `thread` na ref atual.
2. `ja-corrigido` → resposta `confirmado`. `pendente` → status `active` + resposta `reaberto`.
   `nao-verificavel` e demais → só no relatório, sem escrita. Nunca reabrir por incerteza.
3. Mostrar a lista e pedir confirmação antes de postar.

## Registro

Se houver demanda: relatório em `reviews/<data>-pr<n>-correcoes.md` (tabela final com thread, veredito,
ação, commit) e linha no Histórico do `estado.md`; threads paradas em `precisa-decisao` viram itens em
Próximos passos.
