% [P4-ETAPA-07] Consultas executáveis: identificação, consulta, projeção,
% lista de respostas esperadas e explicação.
:- encoding(utf8).
:- module(consultas, [consulta/5, gerar_documentacao/0]).
:- use_module(base).
:- use_module(regras).

consulta(q01, disciplina(alg1, Nome), Nome, ['Algoritmos 1'],
    'Consulta o nome de uma disciplina pela unificação do código com um fato.').
consulta(q02, prerequisito(ed1, Requisito), Requisito, [alg1, mat1],
    'Enumera por backtracking os dois pré-requisitos diretos de Estruturas de Dados.').
consulta(q03, historico(ana, Historico), Historico, [[]],
    'Ana existe, mas não tem aprovações; o histórico vazio é uma resposta válida.').
consulta(q04, pode_matricular(ana, alg1), true, [true],
    'Histórico vazio permite uma disciplina sem pré-requisitos.').
consulta(q05, pode_matricular(ana, alg2), true, [],
    'A consulta falha porque Ana ainda não foi aprovada em Algoritmos 1.').
consulta(q06, pode_matricular(maria, alg2), true, [true],
    'Maria cumpre o pré-requisito direto de Algoritmos 2.').
consulta(q07, requisito_faltante(maria, ed1, Requisito), Requisito, [mat1],
    'Descobre qual aprovação falta para Maria cursar Estruturas de Dados.').
consulta(q08, requisito_faltante(ana, ed1, Requisito), Requisito, [alg1, mat1],
    'Encontra todos os requisitos faltantes, em vez de parar na primeira falha.').
consulta(q09, motivo_indeferimento(joao, alg1, Motivo), Motivo, [ja_cursada],
    'Explica por que uma disciplina já aprovada deve ser indeferida.').
consulta(q10, motivo_indeferimento(ana, mat999, Motivo), Motivo, [inexistente],
    'Rejeita um código que não aparece na grade; o código é informado na consulta.').
consulta(q11, setof(D, pode_matricular(maria, D), Disciplinas), Disciplinas,
    [[alg2, bd1, cal1, eng, fil, fis1, mat1, prog1, soc]],
    'Descobre todas as disciplinas disponíveis para Maria, ordenadas e sem repetições.').
consulta(q12, setof(A, pode_matricular(A, ed1), Alunos), Alunos, [[joao]],
    'Usa a relação no sentido inverso para descobrir quem pode cursar Estruturas de Dados.').
consulta(q13, dependencia(prog3, prog1), true, [true],
    'A recursão deduz uma dependência indireta: Prog 3 exige Prog 2, que exige Prog 1.').
consulta(q14, setof(R, dependencia(prog3, R), Requisitos), Requisitos, [[prog1, prog2]],
    'Busca todos os antecedentes diretos e indiretos, com tabulação e sem duplicatas.').
consulta(q15, avaliar_solicitacao(maria, [alg2, ed1, alg1], D, I), D-I,
    [[alg2]-[indeferida(ed1, faltam([mat1])), indeferida(alg1, ja_cursada)]],
    'Classifica um lote com deferimento, requisito faltante e disciplina já cursada.').
consulta(q16, avaliar_solicitacao(ana, [alg1, alg1, mat999], D, I), D-I,
    [[alg1]-[indeferida(alg1, duplicada), indeferida(mat999, inexistente)]],
    'Aplica a política de duplicatas e informa a disciplina inexistente no mesmo lote.').
consulta(q17, (historico(ana, Antes),
                avaliar_solicitacao(ana, [alg1, alg2], _, _),
                historico(ana, Depois)), Antes-Depois, [[]-[]],
    'Demonstra que deferir uma matrícula não altera os fatos de aprovação do aluno.').
consulta(q18, setof(D, prerequisito(D, alg1), Disciplinas), Disciplinas, [[alg2, ed1]],
    'Descobre quais disciplinas exigem Algoritmos 1 usando a relação de pré-requisito.').

% A documentação é gerada a partir das mesmas consultas que os testes executam.
gerar_documentacao :-
    writeln('# [P4-ETAPA-07] Consultas e resultados esperados'), nl,
    writeln('Carregue `main.pl` conforme o README. Cada consulta usa `findall/3`'),
    writeln('para reunir as respostas em `Resultados`. `[true]` representa uma'),
    writeln('prova de uma consulta fechada; `[]` significa que ela não tem solução.'),
    writeln('`[[]]` significa uma resposta cujo valor é uma lista vazia.'), nl,
    writeln('Variáveis começam com maiúscula. `;` solicita outra resposta no'),
    writeln('interpretador; estas consultas já reúnem todas as respostas em listas.'), nl,
    writeln('Fonte executável: `consultas.pl`. Os resultados são conferidos pela suíte.'), nl,
    forall(consulta(Id, Consulta, Resposta, Esperadas, Explicacao),
           documentar_consulta(Id, Consulta, Resposta, Esperadas, Explicacao)).

documentar_consulta(Id, Consulta, Resposta, Esperadas, Explicacao) :-
    copy_term(Consulta-Resposta, Copia-Projecao),
    numbervars(Copia-Projecao, 0, _),
    format('## ~w~n~n```prolog~n?- findall(', [Id]),
    write_term(Projecao, [quoted(true), numbervars(true)]),
    write(', '),
    write_term(Copia, [quoted(true), numbervars(true), priority(999)]),
    writeln(', Resultados).'),
    writeln('```'), nl,
    writeln('Resultado esperado:'), nl,
    writeln('```prolog'),
    write('Resultados = '), write_term(Esperadas, [quoted(true)]), writeln('.'),
    writeln('```'), nl,
    writeln(Explicacao), nl.
