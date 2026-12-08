# Pasta da demanda (Obsidian)

Cada demanda (SMS, work item, issue) tem uma pasta no cofre do Obsidian. É a fonte única do que foi
analisado, decidido, aprovado e entregue. O chat é efêmero; a pasta é o histórico.

## Localização

```
<obsidian.cofre>/<obsidian.pasta_demandas com {repo} resolvido>/<ID> - <título curto>/
```

- `<ID>` = `work_item.tipo` + número (ex.: `SMS2635739`). Sem `work_item.tipo` no perfil, só o número.
- O título curto vem da US ou é pedido ao usuário; sem acentos problemáticos em nome de pasta não há
  restrição, mas evitar `/ \ : * ? " < > |`.

### Como achar a demanda atual

1. Argumento da skill (`SMS2635739`, `2635739` ou caminho da pasta).
2. Senão, o id extraído do nome da branch atual com `work_item.regex_id`.
3. Procurar no diretório de demandas uma pasta que comece com `<ID>`. Se houver mais de uma, perguntar.
4. Não achou: oferecer criar a partir de `templates/estado-demanda.md` (é escrita local no cofre; avisar
   onde vai criar).

## Estrutura

```
<ID> - <título>/
  estado.md          fase, branch, PRs, gates aprovados, próximos passos
  fonte/             US original (e cópia sem imagens base64), anexos, documento do QA
  analise.md         escopo, RN-xx e CA-xx, referências no código, riscos
  perguntas-po.md    Q-xx: contexto, opções, impacto, status, resposta
  decisoes.md        D-xx: decisão, origem, data, "revoga D-yy"
  spec.md            o quê: CA verificáveis, fora de escopo, decisões aplicadas
  plan.md            como: tarefas T-xx com arquivos, teste e verificação
  validacao.md       matriz CA → teste → evidência; contagens de teste
  divergencias/      DIV-xx do QA e retorno do dev
  pr.md              título e descrição gerados, links dos PRs
  reviews/           relatórios de /esteira:pr-revisar e /esteira:pr-corrigir (um por execução)
```

Nem toda demanda tem todos os arquivos. Cada skill cria só o que produz.

## IDs estáveis

| Prefixo | O que é | Onde nasce |
|---|---|---|
| `RN-xx` | Regra de negócio da US | `analise.md` (mantém o número da US quando ela já numera) |
| `CA-xx` | Critério de aceite verificável | `analise.md` / `spec.md` |
| `Q-xx` | Pergunta para a PO | `perguntas-po.md` |
| `D-xx` | Decisão tomada | `decisoes.md` |
| `T-xx` | Tarefa do plan | `plan.md` |
| `DIV-xx` | Divergência apontada pelo QA | `divergencias/` (mantém o número do QA) |

Um ID nunca é reaproveitado. Decisão que muda gera um D novo com `revoga D-yy`; a antiga fica marcada
como revogada, não é apagada.

## `estado.md`

Frontmatter lido pelas skills, corpo livre para humanos:

```markdown
---
id: SMS2635739
titulo: Arquivo BPA
repo: Moderna.Net
fase: implementacao        # analise | aguardando-po | spec-plan | implementacao | validacao | pr | review | correcoes | qa | concluida
branch: features/SMS2635739
base: Inovacao-Faturamento
prs: [10393]
gates:                     # registro do que foi aprovado, por quem e quando
  - { o_que: "spec e plan", quando: "2026-11-16", como: "usuário: 'Aprovar ambos'" }
atualizado: 2026-12-08
---

## Agora
- O que está em andamento, em uma ou duas linhas.

## Próximos passos
- [ ] ...

## Histórico
- 2026-12-08 · pr-revisar · 7 achados, 2 descartados na verificação (reviews/2026-12-08-pr-10393.md)
```

Toda skill que age sobre a demanda:

1. Atualiza `fase` se mudou e `atualizado`.
2. Acrescenta uma linha no **Histórico** (data · skill · resultado · arquivo gerado).
3. Ajusta **Agora** e **Próximos passos**.
4. Registra em `gates` toda aprovação explícita recebida, com as palavras do usuário.

## Escrita no cofre

- Pelo sistema de arquivos, em UTF-8 sem BOM, com quebras de linha LF.
- Links internos no formato do Obsidian (`[[decisoes#D-03]]`) são bem-vindos, não obrigatórios.
- Nunca gravar segredo, connection string ou valor de credencial.
