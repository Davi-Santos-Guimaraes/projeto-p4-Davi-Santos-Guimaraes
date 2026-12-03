# [P4-ETAPA-07] Consultas e resultados esperados

Carregue `main.pl` conforme o README. Cada consulta usa `findall/3`
para reunir as respostas em `Resultados`. `[true]` representa uma
prova de uma consulta fechada; `[]` significa que ela não tem solução.
`[[]]` significa uma resposta cujo valor é uma lista vazia.

Variáveis começam com maiúscula. `;` solicita outra resposta no
interpretador; estas consultas já reúnem todas as respostas em listas.

Fonte executável: `consultas.pl`. Os resultados são conferidos pela suíte.

## q01

```prolog
?- findall(A, disciplina(alg1,A), Resultados).
```

Resultado esperado:

```prolog
Resultados = ['Algoritmos 1'].
```

Consulta o nome de uma disciplina pela unificação do código com um fato.

## q02

```prolog
?- findall(A, prerequisito(ed1,A), Resultados).
```

Resultado esperado:

```prolog
Resultados = [alg1,mat1].
```

Enumera por backtracking os dois pré-requisitos diretos de Estruturas de Dados.

## q03

```prolog
?- findall(A, historico(ana,A), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[]].
```

Ana existe, mas não tem aprovações; o histórico vazio é uma resposta válida.

## q04

```prolog
?- findall(true, pode_matricular(ana,alg1), Resultados).
```

Resultado esperado:

```prolog
Resultados = [true].
```

Histórico vazio permite uma disciplina sem pré-requisitos.

## q05

```prolog
?- findall(true, pode_matricular(ana,alg2), Resultados).
```

Resultado esperado:

```prolog
Resultados = [].
```

A consulta falha porque Ana ainda não foi aprovada em Algoritmos 1.

## q06

```prolog
?- findall(true, pode_matricular(maria,alg2), Resultados).
```

Resultado esperado:

```prolog
Resultados = [true].
```

Maria cumpre o pré-requisito direto de Algoritmos 2.

## q07

```prolog
?- findall(A, requisito_faltante(maria,ed1,A), Resultados).
```

Resultado esperado:

```prolog
Resultados = [mat1].
```

Descobre qual aprovação falta para Maria cursar Estruturas de Dados.

## q08

```prolog
?- findall(A, requisito_faltante(ana,ed1,A), Resultados).
```

Resultado esperado:

```prolog
Resultados = [alg1,mat1].
```

Encontra todos os requisitos faltantes, em vez de parar na primeira falha.

## q09

```prolog
?- findall(A, motivo_indeferimento(joao,alg1,A), Resultados).
```

Resultado esperado:

```prolog
Resultados = [ja_cursada].
```

Explica por que uma disciplina já aprovada deve ser indeferida.

## q10

```prolog
?- findall(A, motivo_indeferimento(ana,mat999,A), Resultados).
```

Resultado esperado:

```prolog
Resultados = [inexistente].
```

Rejeita um código que não aparece na grade; o código é informado na consulta.

## q11

```prolog
?- findall(B, setof(A,pode_matricular(maria,A),B), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[alg2,bd1,cal1,eng,fil,fis1,mat1,prog1,soc]].
```

Descobre todas as disciplinas disponíveis para Maria, ordenadas e sem repetições.

## q12

```prolog
?- findall(B, setof(A,pode_matricular(A,ed1),B), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[joao]].
```

Usa a relação no sentido inverso para descobrir quem pode cursar Estruturas de Dados.

## q13

```prolog
?- findall(true, dependencia(prog3,prog1), Resultados).
```

Resultado esperado:

```prolog
Resultados = [true].
```

A recursão deduz uma dependência indireta: Prog 3 exige Prog 2, que exige Prog 1.

## q14

```prolog
?- findall(B, setof(A,dependencia(prog3,A),B), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[prog1,prog2]].
```

Busca todos os antecedentes diretos e indiretos, com tabulação e sem duplicatas.

## q15

```prolog
?- findall(A-B, avaliar_solicitacao(maria,[alg2,ed1,alg1],A,B), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[alg2]-[indeferida(ed1,faltam([mat1])),indeferida(alg1,ja_cursada)]].
```

Classifica um lote com deferimento, requisito faltante e disciplina já cursada.

## q16

```prolog
?- findall(A-B, avaliar_solicitacao(ana,[alg1,alg1,mat999],A,B), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[alg1]-[indeferida(alg1,duplicada),indeferida(mat999,inexistente)]].
```

Aplica a política de duplicatas e informa a disciplina inexistente no mesmo lote.

## q17

```prolog
?- findall(A-D, (historico(ana,A),avaliar_solicitacao(ana,[alg1,alg2],B,C),historico(ana,D)), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[]-[]].
```

Demonstra que deferir uma matrícula não altera os fatos de aprovação do aluno.

## q18

```prolog
?- findall(B, setof(A,prerequisito(A,alg1),B), Resultados).
```

Resultado esperado:

```prolog
Resultados = [[alg2,ed1]].
```

Descobre quais disciplinas exigem Algoritmos 1 usando a relação de pré-requisito.

