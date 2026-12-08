---
id: arquivo-proibido-no-pr
title: Arquivo local, gerado ou sensível entrou no PR
severity: error
category: seguranca
glob: []
status: active
---

## Problema

O PR inclui arquivo que não deveria ser versionado: configuração local, segredo, saída de build,
binário grande, log.

## Como detectar

Na lista completa de arquivos do PR (com `git diff --name-status`):

- Caminhos que casam com `seguranca.nunca_ler` ou `seguranca.arquivos_locais_modificados` do perfil.
  **Não abrir o conteúdo**: o nome basta.
- `bin/`, `obj/`, `node_modules/`, `dist/`, `*.log`, `*.user`, `.vs/`, `.idea/`.
- Binário novo acima de 1 MB (`git diff --stat` / `git cat-file -s`).
- Arquivo que o `.gitignore` ignora mas foi adicionado à força.

## Não apontar quando

- O arquivo de configuração é um modelo sem valores (`*.example`, `*.template`, `appsettings.json` sem
  segredos que o projeto versiona de propósito).

## Padrão esperado

Remover do PR. Se for segredo, tratar também pela regra `segredo-no-codigo`.
