---
id: segredo-no-codigo
title: Credencial, token ou connection string no código versionado
severity: error
category: seguranca
glob: ["**/*"]
status: active
---

## Problema

Uma linha adicionada contém um segredo: senha, token, chave de API, PAT, connection string com usuário e
senha, chave privada.

## Como detectar

- Atribuição a nomes como `password`, `senha`, `pwd`, `secret`, `token`, `apikey`, `api_key`,
  `connectionString` com valor literal não vazio.
- Padrões conhecidos: `-----BEGIN ... PRIVATE KEY-----`, `ghp_`, `github_pat_`, `AKIA`, `xox[bp]-`,
  `Password=...;` dentro de string de conexão.
- Base64 longo atribuído a variável com nome de credencial.

## Não apontar quando

- O valor é um placeholder evidente (`<senha>`, `***`, `changeme`, `{{token}}`, vazio).
- O valor vem de variável de ambiente, cofre ou configuração externa.
- É dado de teste documentado como fictício (CNPJ de exemplo, usuário de teste local).

## Padrão esperado

Ler de variável de ambiente, cofre de segredos ou arquivo de configuração fora do controle de versão.
Se o segredo já foi commitado, ele precisa ser trocado, não só removido.
