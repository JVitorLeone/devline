# esteira

Plugin do Claude Code com uma esteira de desenvolvimento que funciona em qualquer repositório.

**A skill guarda o processo; o repositório guarda as regras.** Nada aqui cita projeto, tabela ou
framework: comandos, regras de review, convenções e fonte da US vêm de um perfil por repositório. O
histórico de cada demanda fica numa pasta do Obsidian.

## Skills

| Comando | O que faz |
|---|---|
| `/esteira:setup` | Gera a configuração pessoal (cofre do Obsidian, credenciais) e o perfil do repositório. `--verificar` confere um perfil existente. |
| `/esteira:status` | Onde a demanda está e qual o próximo passo. Cria a pasta da demanda. `--todas` lista as demandas do repositório. |
| `/esteira:pr-abrir` | Conferência prévia (conflitos, fatiamento, convenções, review) e PR com título e descrição padronizados. |
| `/esteira:pr-revisar` | Review por regras do repositório, avaliação em lote, verificação adversarial dos achados, postagem com confirmação. |
| `/esteira:pr-corrigir` | Classifica as threads do PR contra o código atual, corrige, responde com evidência. `--conferir` reabre threads resolvidas sem correção. |

Agentes internos: `avaliador-regras` e `verificador-achados`.

## Instalação

```bash
# 1. Registrar o marketplace (repositório privado: o git local precisa ter acesso)
claude plugin marketplace add <usuario>/<repositorio>

# 2. Instalar
claude plugin install esteira@esteira-marketplace
```

Para desenvolver o plugin sem instalar: `claude --plugin-dir <caminho deste repositório>`.

Depois, em cada repositório: `/esteira:setup`.

## Pré-requisitos

- Windows PowerShell 5.1 ou PowerShell 7 (scripts em `scripts/`).
- Azure DevOps: PAT numa variável de ambiente (padrão `ADO_PAT`) com Code (Read & Write), Pull Request
  Threads (Read & Write) e Work Items (Read).
- GitHub: `gh` autenticado.
- Obsidian: só a pasta do cofre no disco (a API REST não é necessária).

## Estrutura

```
.claude-plugin/   plugin.json e marketplace.json
skills/           uma pasta por skill (SKILL.md)
agents/           subagentes usados pelas skills
references/       documentos compartilhados: princípios, perfil, pasta da demanda, regras, plataformas
templates/        modelos de perfil, estado da demanda, descrição e comentários de PR
regras-base/      regras de review genéricas (ativadas por review.regras_base no perfil)
scripts/          ado.ps1 (Azure DevOps) e filtrar-regras.ps1 (glob de regras)
```

## Roteiro

- [x] Fase 0: setup, status
- [x] Fase 3: pr-abrir, pr-revisar, pr-corrigir
- [ ] Fase 1: demanda-analisar, demanda-decisoes, demanda-spec-plan
- [ ] Fase 1: demanda-executar, demanda-validar, demanda-divergencias (QA)
- [ ] Fase 2: ui-validar (regras de UI por projeto)
- [ ] Sonar como fonte do pr-corrigir
- [ ] Evals (`claude plugin eval`)
