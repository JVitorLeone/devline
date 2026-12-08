---
id: codigo-de-depuracao
title: Código de depuração esquecido
severity: warning
category: higiene
glob: ["**/*.{cs,vb,js,ts,tsx,jsx,py,java,kt,go,rb,php,cshtml,razor,html,vue}"]
status: active
---

## Problema

Restos de depuração entraram no código: logs temporários, pontos de parada, código comentado em bloco.

## Como detectar

- `console.log`, `console.debug`, `debugger;`, `alert(` de teste, `print(` de diagnóstico,
  `Debug.WriteLine`, `System.Diagnostics.Debugger.Break()`, `Thread.Sleep` sem motivo aparente.
- Bloco de 3 ou mais linhas de código comentado adicionado no diff.
- `TODO`/`FIXME` novo sem referência a work item.

## Não apontar quando

- O projeto usa esse mecanismo como log oficial (ex.: logger configurado que escreve no console em
  aplicação de linha de comando).
- O arquivo é de teste, exemplo ou script de diagnóstico explícito.

## Padrão esperado

Remover antes do PR, ou trocar pelo mecanismo de log do projeto.
