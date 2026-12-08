# Perfil do repositório e configuração do usuário

São dois arquivos com papéis diferentes:

| Arquivo | Escopo | Conteúdo |
|---|---|---|
| Configuração do usuário | Pessoal, vale para todos os repositórios | Onde fica o cofre do Obsidian, variáveis de credencial, identidade |
| Perfil do repositório | Um repositório | Plataforma, comandos, regras, convenções, fonte da US |

Os dois são YAML. Quem lê é a skill (o modelo), não um script: os scripts recebem os valores já
resolvidos por parâmetro.

## Onde ficam

**Configuração do usuário:** `~/.claude/esteira/config.yml`.

**Perfil do repositório**, procurado nesta ordem (o primeiro que existir vence):

1. `<raiz do repositório>/.claude/esteira.yml`: versionado, compartilhado com quem usa o repositório.
2. `~/.claude/esteira/repos/<nome-do-repo>.yml`: pessoal, fora do repositório.

`<nome-do-repo>` é o último segmento da URL de `git remote get-url origin`, sem `.git` (para Azure DevOps,
o nome depois de `_git/`). Sem remote, o nome da pasta raiz. Assim, todas as worktrees do mesmo repositório
usam o mesmo perfil.

Para achar a raiz: `git rev-parse --show-toplevel`.

Se nenhum perfil existir, a skill para e sugere `/esteira:setup`. Não inventa um perfil na hora.

## Configuração do usuário (`config.yml`)

```yaml
obsidian:
  cofre: "D:/caminho/do/cofre"            # pasta que contém .obsidian/
  pasta_demandas: "Esteira/{repo}"        # relativa ao cofre; {repo} = nome-do-repo
credenciais:
  azure_devops_pat: ADO_PAT               # NOME da variável de ambiente, nunca o valor
  github: gh                              # gh CLI autenticado (ou nome de variável com token)
identidade:
  nome: "Nome Sobrenome"                  # usado para filtrar "minhas" threads e blame
  emails: []                              # opcional; nunca enviado a serviço externo sem pedido
idioma: pt-BR
```

O cofre é acessado **pelo sistema de arquivos**. A API REST do Obsidian é opcional e não é usada pelas
skills (a ferramenta Bash pode não alcançar 127.0.0.1).

## Perfil do repositório (`esteira.yml`)

```yaml
versao_perfil: 1
repo: Nome.Do.Repo                        # nome-do-repo, para conferência

plataforma: azure-devops                  # azure-devops | github
branches:
  principal: main                         # branch padrão do repositório
  destinos_comuns: [main]                 # destinos de PR mais usados; a skill pergunta se houver mais de um
  padrao_feature: "features/{tipo}{id}"   # padrão de nome; {tipo} e {id} vêm de work_item

work_item:
  tipo: SMS                               # prefixo usado no nome da branch e no escopo do commit
  regex_id: "(?:SMS[-_]?)?(\\d{6,8})"     # extrai o id do nome da branch

fonte_us:                                 # de onde vem a especificação; varia por projeto
  tipo: arquivo                           # arquivo | azure-devops-workitem | github-issue | obsidian
  local: "~/Downloads"                    # pasta onde procurar, quando tipo = arquivo
  observacoes: "US em .md com imagens base64: gerar cópia sem as imagens antes de ler"

comandos:
  build: "..."                            # comando completo, testado no setup
  testes: "..."                           # suíte padrão; aceita {filtro}
  testes_filtro: "..."                    # como filtrar por área/classe, se diferente
  lint: ""                                # opcional
  observacoes: "sem VPN os testes de banco saem como ignorados"
  alertar_ignorados: true                 # ignorado inesperado invalida o resultado

e2e:
  disponivel: true
  como_subir: "..."                       # comando ou referência ao .claude/launch.json
  exige_permissao: true

review:
  regras: ["docs/code-review/rules"]      # pastas de regras no formato de formato-regras.md
  regras_base: false                      # incluir as regras genéricas do plugin (regras-base/)
  limite_linhas_lote: 1500                # acima disso o lote de uma categoria é fatiado
  postar_checklist: false                 # postar no PR um resumo com o resultado de cada regra

fatiamento_pr:                            # grupos de arquivos que não podem ir no mesmo PR que o resto
  - nome: camada-de-dados
    arquivos: ["**/*.edmx", "**/Database.SQL/**"]
    pode_acompanhar: ["**/Resources/*.resx"]

convencoes:
  commit: conventional                    # conventional | livre | "<regex>"
  titulo_pr: "{tipo}({id}): {descricao}"
  idioma: pt-BR
  atribuicao_ia: proibida                 # proibida | permitida
  limite_descricao_pr: 4000               # Azure DevOps corta em 4000 caracteres

seguranca:
  nunca_ler: ["**/web.config", "**/app.config", "**/.env*"]
  comandos_proibidos: ["sqlcmd"]
  arquivos_locais_modificados: ["**/web.config"]   # costumam estar alterados; stash só deles ao trocar de branch

ui:
  regras: []                              # pastas ou arquivos de regras de UI do projeto; vazio = sem regras
  url_base: ""                            # onde a aplicação sobe localmente

receitas:                                 # skills de domínio que a execução deve usar
  - quando: "adicionar coluna em tabela existente"
    skill: nome-da-skill-do-repo

conhecimento:                             # onde mais procurar contexto do projeto
  - "CLAUDE.md"
  - "docs/"
```

### Regras de leitura

- Campo ausente = "não sei". A skill pergunta quando precisar, não assume.
- `comandos.*` com `{filtro}`: substituir pelo filtro escolhido; sem filtro, remover o trecho.
- Globs seguem a sintaxe de `formato-regras.md` e são comparados sem diferenciar maiúsculas.
- `nunca_ler` e `comandos_proibidos` somam-se ao que o `CLAUDE.md` do repositório proíbe; na dúvida, vale
  o mais restritivo.
