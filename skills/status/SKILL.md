---
name: status
description: Mostra em que ponto está uma demanda (SMS, work item, issue) e qual é o próximo passo da esteira, lendo a pasta da demanda no Obsidian; sem argumento, usa a demanda da branch atual ou lista as demandas abertas do repositório. Também cria a pasta da demanda quando ela ainda não existe. Use quando o usuário perguntar "onde parei", "status da SMS", "qual o próximo passo" ou começar a trabalhar numa demanda.
argument-hint: "[id da demanda | --todas]"
---

# Esteira: status

Leia `${CLAUDE_PLUGIN_ROOT}/references/pasta-demanda.md` (estrutura, `estado.md`, como achar a demanda)
e `${CLAUDE_PLUGIN_ROOT}/references/perfil-repositorio.md` (onde ficam perfil e configuração).

## 1. Carregar contexto

- Configuração do usuário e perfil do repositório. Sem configuração ou sem perfil: parar e sugerir
  `/esteira:setup`.
- Diretório de demandas = `obsidian.cofre` + `obsidian.pasta_demandas` com `{repo}` resolvido.

## 2. Resolver a demanda

- `--todas`: listar todas as pastas do diretório de demandas com `fase` e `atualizado` do `estado.md`,
  das mais recentes para as mais antigas; destacar as que não estão `concluida`. Fim.
- Com id ou sem argumento: seguir "Como achar a demanda atual" em `pasta-demanda.md`.
- Não encontrada: perguntar se cria. Pedir o título curto (ou tirar da fonte da US, se o perfil disser
  qual é e ela estiver acessível). Criar a pasta com `${CLAUDE_PLUGIN_ROOT}/templates/estado-demanda.md`
  preenchido (branch e base atuais, se a branch for da demanda). Mostrar o caminho criado.

## 3. Montar o quadro

Ler `estado.md` e listar o que existe na pasta. Completar com o estado real, que pode ter andado fora da
esteira:

- `git status -sb` e `git log --oneline -5` da branch da demanda (só se for a branch atual; não trocar
  de branch).
- Commits à frente/atrás de `origin/<base>`.
- Para cada PR em `prs`: status, threads ativas e voto, pelo adaptador (`references/plataformas.md`).
  Só leitura.

Se o estado real diverge do `estado.md` (PR mesclado, commits novos, branch diferente), dizer e oferecer
atualizar o `estado.md`.

## 4. Responder

Formato curto:

```
SMS2635739 - Arquivo BPA · fase: review · atualizado 2026-12-07
Branch features/SMS2635739 (2 à frente de origin/Inovacao-Faturamento, nada pendente)
PR 10393: ativo · 4 threads ativas · 1 aprovação

Agora: <linha "Agora" do estado.md>
Próximo passo: <o primeiro item aberto de "Próximos passos", ou o que a fase sugere>
```

Sugestão de próximo passo pela fase:

| Fase | Sugestão |
|---|---|
| `implementacao` com trabalho pronto | `/esteira:pr-revisar` (local) e depois `/esteira:pr-abrir` |
| `pr` / `review` com threads ativas | `/esteira:pr-corrigir <pr>` |
| `review` sem threads ativas | `/esteira:pr-corrigir <pr> --conferir` ou aguardar revisores |
| demais fases | o que estiver em "Próximos passos"; as skills de análise, spec, execução, validação e UI ainda não existem nesta versão do plugin |

Não executar a próxima skill sozinho: sugerir e esperar.
