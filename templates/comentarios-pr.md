# Modelos de comentário em PR

Cada bloco abaixo é um modelo. Preencher, gravar num arquivo `.md` UTF-8 e enviar pelo adaptador.
Sem atribuição a IA quando o perfil proíbe. Os marcadores entre colchetes no início (`[ERROR]`,
`Regra:`) são lidos pelas skills em execuções futuras: não traduzir nem mudar.

## achado

```
🔎 [{{SEVERIDADE}}] — Regra: {{rule_id}}

{{descricao}}

**Sugestão:**
{{sugestao}}
```

(Omitir o bloco **Sugestão** quando vazio.)

## checklist

```
## Checklist de code review

{{data}} · {{n_regras}} regras avaliadas · {{n_achados}} achados

| Regra | Severidade | Resultado |
|---|---|---|
| {{id}} | {{severidade}} | ✅ Passou / ❌ N ocorrência(s) / ⏭ Não se aplica / ⚠ Não avaliada ({{motivo}}) |
```

## corrigido

```
Corrigido em {{sha_curto}}: {{o_que_mudou_em_uma_frase}}.
```

## ja-corrigido

```
Já estava corrigido em {{sha_curto}} ({{arquivo}}:{{linha}}): {{evidencia_em_uma_frase}}.
```

## mantido (wontFix)

```
Mantido como está: {{motivo}}.

{{evidencia: arquivo:linha, regra do repositório ou decisão D-xx da demanda}}
```

## confirmado (conferência de thread resolvida)

```
✅ Correção confirmada no código ({{sha_curto}}, {{arquivo}}:{{linha}}).
```

O texto "Correção confirmada no código" é o marcador de thread já conferida.

## reaberto (conferência de thread resolvida)

```
🔄 [REABERTO]{{ — Regra: rule_id, se houver}}

A thread foi marcada como resolvida, mas o código em {{sha_curto}} ainda não reflete o pedido.

**O que falta:** {{explicacao com arquivo:linha}}
```
