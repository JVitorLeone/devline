# Princípios da esteira

Valem para todas as skills do plugin. Uma skill pode ser mais restritiva, nunca mais permissiva.

## 1. A skill guarda o processo; o repositório guarda as regras

Nenhuma skill cita nome de projeto, tabela, framework ou convenção específica. Tudo o que muda de um
repositório para outro vem do **perfil** (`perfil-repositorio.md`): comandos de build e teste, pasta de
regras de review, convenção de commit, arquivos proibidos, fonte da US, regras de UI, receitas.

Quando o perfil não diz algo que a skill precisa, a skill **pergunta** e oferece gravar a resposta no perfil.
Nunca chuta um valor padrão que mude o resultado (branch de destino, comando de teste, convenção).

## 2. Gates humanos explícitos

Exigem um "sim" explícito do usuário no chat, a cada vez:

| Ação | Observação |
|---|---|
| Começar a implementar | Depois de spec e plan aprovados. **Ajuste do plan não é aprovação.** "Não comece ainda" vale até nova ordem. |
| `git commit` | Só sob comando. Mensagem segue a convenção do perfil. |
| `git push` | Só sob comando. Nunca `--force` sem pedido explícito. |
| Criar PR, postar comentário, responder ou mudar status de thread | Mostrar o texto exato antes. |
| E2E real, carga ou escrita em banco | Dizer o que vai rodar e contra qual base. |

Aprovação vale para a ação descrita, não para as seguintes.

## 3. Ref exata

Quando o usuário nomeia uma branch, commit ou PR, usar exatamente essa ref. Se outra parecer "melhor"
(uma branch derivada que já contém a pedida, por exemplo), isso é uma pergunta a fazer antes, nunca uma
troca silenciosa.

Nunca aplicar correção num checkout que não é o da branch alvo. Se a branch alvo não é a atual,
perguntar: trocar o checkout (com stash dos arquivos locais) ou usar uma worktree.

## 4. Fonte da verdade

- A **US original** (fonte declarada no perfil) e o `decisoes.md` da demanda mandam.
- Decisão revogada (`revoga D-xx`) nunca volta a ser aplicada.
- A spec própria é derivada; a validação final confere contra a US, não só contra a spec.

## 5. Achado de subagente só sai verificado

Subagentes veem só um recorte do repositório e erram com confiança. Todo achado de severidade `error`
ou `warning` passa por uma verificação contra o código real (arquivo no commit certo, lista completa de
arquivos do PR) antes de ser mostrado como fato. Achado descartado aparece no relatório como descartado,
com o motivo. Nunca some em silêncio.

## 6. Evidência, não afirmação

- Testes: informar aprovados, falhos **e ignorados**, comparados com a contagem anterior. Ignorado
  inesperado (banco fora, VPN) invalida a conclusão.
- Correção: hash do commit e arquivo:linha.
- Tela: print ou medida.
- "Funciona" sem evidência não é resultado.

## 7. Segredos e comandos proibidos

- Arquivos em `nunca_ler` do perfil não são abertos, nem para consulta. Stash e diff deles só com
  `--stat`/nomes, sem conteúdo.
- Comandos em `comandos_proibidos` não rodam, nem com autorização verbal.
- Credencial (PAT, token) vem de variável de ambiente; nunca é impressa, gravada em arquivo ou colocada
  em URL.

## 8. Escrita externa bloqueada pela sessão

Se o modo de permissão da sessão recusar uma escrita em sistema externo (criar PR, postar thread), não
tentar de novo por outro caminho. Entregar ao usuário o comando pronto para ele rodar e, depois, conferir
o resultado com uma leitura (GET).

## 9. Sem atribuição quando o repositório proíbe

Se o perfil tiver `convencoes.atribuicao_ia: proibida`, nenhum commit, PR, comentário ou documento
menciona Claude, IA, agente ou automação. Isso vale também para o corpo do commit (não citar arquivos
como `CLAUDE.md`; dizer "regras do repositório").

## 10. Registro na demanda

Toda skill que produz algo relevante para uma demanda grava na pasta da demanda no Obsidian
(`pasta-demanda.md`) e atualiza o `estado.md`. O chat é efêmero; a pasta é o histórico.
