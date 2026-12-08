---
id: erro-interno-exposto
title: Mensagem de exceção ou stack trace devolvido ao usuário
severity: warning
category: seguranca
glob: ["**/*.{cs,vb,js,ts,py,java,kt,go,rb,php}"]
status: active
---

## Problema

Um `catch` devolve ao cliente (resposta HTTP, JSON, tela) o texto da exceção, o stack trace ou detalhes
internos (SQL, caminho de arquivo, nome de servidor).

## Como detectar

- `ex.Message`, `ex.ToString()`, `e.stack`, `str(e)`, `traceback` atribuído ao corpo da resposta, a uma
  propriedade de mensagem devolvida ao front ou a um alerta de tela.

## Não apontar quando

- A exceção é de domínio, criada pelo próprio código com mensagem amigável e traduzida.
- O destino é log interno, não o cliente.

## Padrão esperado

Registrar o detalhe no log e devolver mensagem genérica (ou a mensagem de domínio) ao usuário.
