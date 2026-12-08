---
id: teste-para-codigo-novo
title: Lógica nova sem teste no mesmo PR
severity: warning
category: testes
glob: ["**/*.{cs,vb,js,ts,py,java,kt,go,rb,php}"]
status: active
---

## Problema

O diff adiciona lógica de negócio (método público novo, regra, cálculo, validação) e o PR não traz teste
que a exercite.

## Como detectar

- Método ou função pública nova com desvio de fluxo (`if`, `switch`, laço, cálculo) em arquivo que não é
  de teste.
- Na **lista completa de arquivos do PR**, nenhum arquivo de teste correspondente (mesmo nome de classe
  ou módulo com sufixo/prefixo de teste) criado ou alterado.

## Não apontar quando

- O teste existe em outro arquivo do PR (conferir a lista completa antes de apontar).
- A mudança é só de interface: DTO, mapeamento direto, configuração, view sem lógica.
- O projeto não tem infraestrutura de teste para essa camada (dizer isso no relatório em vez de apontar).

## Padrão esperado

Teste do caminho feliz e dos desvios relevantes, no padrão de nome e pasta já usado no repositório.
