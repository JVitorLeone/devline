---
name: setup
description: Configura a esteira para o usuário e para o repositório atual. Detecta plataforma (Azure DevOps ou GitHub), stack, comandos de build e teste, pasta de regras de review, convenções de commit e PR, arquivos sensíveis e skills do repositório, e grava o perfil do repositório e a configuração pessoal (cofre do Obsidian, variáveis de credencial). Use na primeira vez que a esteira roda num repositório, quando outra skill da esteira disser que falta perfil, ou com "--verificar" para conferir um perfil existente.
argument-hint: "[--verificar]"
---

# Esteira: setup

Antes de começar, leia `${CLAUDE_PLUGIN_ROOT}/references/principios.md` e
`${CLAUDE_PLUGIN_ROOT}/references/perfil-repositorio.md`. O schema e a ordem de busca dos arquivos estão
lá; esta skill só descreve como preenchê-los.

## Modo `--verificar`

Com um perfil existente: conferir que cada caminho existe, que `git remote` bate com `plataforma`, que a
pasta de regras tem regras válidas (`filtrar-regras.ps1` com uma lista vazia: `invalidas` deve estar
vazio) e que o cofre do Obsidian existe. Comandos de build/teste só rodam se o usuário pedir. Relatar o
que está desatualizado e propor a correção. Não grava sem aprovação.

## Passo 1: configuração do usuário

Se `~/.claude/esteira/config.yml` não existe:

1. **Cofre do Obsidian.** Procurar pastas que contenham `.obsidian/` (até 3 níveis) em `~/Documents`,
   `~` e na raiz dos discos locais. Mostrar as encontradas, com as pastas de primeiro nível de cada uma,
   e perguntar qual usar. Perguntar também a pasta das demandas dentro do cofre, sugerindo uma que já
   exista com cara de projeto (ex.: `Codex/{repo}/Demandas`) ou `Esteira/{repo}`.
2. **Credenciais.** Só os nomes das variáveis de ambiente. Para Azure DevOps, verificar se `ADO_PAT`
   existe no nível User ou Process (sem imprimir o valor). Para GitHub, `gh auth status`.
3. **Identidade.** Nome como aparece na plataforma. No Azure DevOps, `ado.ps1 -Acao eu` devolve o nome
   do dono do PAT: oferecer esse.
4. Mostrar o YAML final (modelo em `${CLAUDE_PLUGIN_ROOT}/templates/config-usuario.yml`) e gravar após
   o "sim".

## Passo 2: detectar o repositório

Rodar a partir de `git rev-parse --show-toplevel`. Coletar, sem alterar nada:

| Item | Como detectar |
|---|---|
| Nome e plataforma | `git remote get-url origin` (`dev.azure.com`/`visualstudio.com` = azure-devops; `github.com` = github) |
| Branch principal | `git symbolic-ref refs/remotes/origin/HEAD`; destinos comuns pelos PRs recentes (`ado.ps1 -Acao prs-ativos` ou `gh pr list`) |
| Padrão de branch e work item | `git branch -r --sort=-committerdate \| head -50`: extrair o padrão dominante e o regex do id |
| Convenção de commit | `git log --no-merges --format=%s -100`: proporção de `tipo(escopo): ...` |
| Atribuição de IA | `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`: procurar proibição de Co-Authored-By/menção a IA |
| Stack | `*.sln`, `*.csproj` (`<Project Sdk=` = SDK-style), `package.json`, `pom.xml`, `build.gradle`, `go.mod`, `pyproject.toml` |
| Build e teste | `CLAUDE.md`, `README`, scripts do `package.json`, pipelines (`azure-pipelines*.yml`, `.github/workflows`), `.claude/launch.json`. Ver também a memória do projeto, se houver |
| Regras de review | Pastas com `.md` cujo frontmatter tem `id`, `severity` e `glob` (`docs/code-review/rules` é comum) |
| Regras de UI | `docs/ui*`, `design-system`, guias de estilo citados no `CLAUDE.md` |
| Fatiamento de PR | Regras do `CLAUDE.md` do tipo "X vai em PR separado" |
| Sensíveis | `web.config`, `app.config`, `appsettings.*.json`, `.env*`, `*.pfx`, `*.pem` presentes; proibições do `CLAUDE.md` |
| Comandos proibidos | Proibições explícitas do `CLAUDE.md` |
| Receitas | `.claude/skills/*/SKILL.md` do repositório: nome + descrição |
| Fonte da US | Perguntar: arquivo (onde), work item do Azure DevOps, issue do GitHub ou nota do Obsidian. Varia por projeto |

Nunca abrir arquivos sensíveis para detectar algo: o nome basta.

## Passo 3: validar comandos

Para `comandos.build` e `comandos.testes`, propor o comando e perguntar se pode rodar uma vez para
validar (avisar a duração esperada; rodar em segundo plano se passar de 2 minutos). Registrar no
`observacoes` o que aprender (ex.: "sem VPN, testes de banco saem ignorados"). Se o usuário não quiser
rodar, gravar o comando marcado como `# não validado`.

## Passo 4: escolher onde gravar o perfil

Perguntar:

- **Pessoal** (`~/.claude/esteira/repos/<repo>.yml`): padrão. Não toca no repositório.
- **Versionado** (`<repo>/.claude/esteira.yml`): o time compartilha. Não commitar sem pedido.

## Passo 5: revisar e gravar

Mostrar o YAML completo, com um comentário curto em cada valor detectado dizendo de onde veio
(`# do CLAUDE.md`, `# de 87/100 commits`). Itens não detectados ficam ausentes, não chutados. Gravar após
o "sim" e mostrar o caminho.

## Passo 6: próximos passos

Sugerir, conforme o que existe:

- Sem pasta de regras de review: ativar `review.regras_base: true` e, depois, extrair regras do
  `CLAUDE.md` para uma pasta própria (oferecer fazer, uma regra por arquivo, no formato de
  `${CLAUDE_PLUGIN_ROOT}/references/formato-regras.md`).
- `/esteira:status` para ver ou criar a demanda da branch atual.
