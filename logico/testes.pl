% [P4-ETAPA-07] Testes plunit dos casos do projeto e das consultas.
:- encoding(utf8).
:- use_module(library(plunit)).
:- use_module(base).
:- use_module(regras).
:- use_module(consultas).

% Além de conferir o conteúdo, estes auxiliares exigem uma única solução.
avaliar_unico(Aluno, Pedidos, D, I) :-
    findall(Ds-Is, avaliar_solicitacao(Aluno, Pedidos, Ds, Is), Respostas),
    Respostas = [D-I].

entrada_unica(Grade, Historico, Pedidos, D, I) :-
    findall(Ds-Is, avaliar_entrada(Grade, Historico, Pedidos, Ds, Is), Respostas),
    Respostas = [D-I].

:- begin_tests(casos_especificacao).

test(norm_01, true(D-I == [alg1]-[])) :-
    avaliar_unico(ana, [alg1], D, I).
test(norm_02, true(D-I == [alg2]-[])) :-
    avaliar_unico(maria, [alg2], D, I).
test(norm_03, true(D-I == []-[indeferida(alg2, faltam([alg1]))])) :-
    avaliar_unico(ana, [alg2], D, I).
test(norm_04, true(D-I == []-[indeferida(cal1, ja_cursada)])) :-
    avaliar_unico(calculo, [cal1], D, I).
test(norm_05, true(D-I == [ed1]-[])) :-
    avaliar_unico(joao, [ed1], D, I).
test(norm_06, true(D-I == [soc, fil]-[])) :-
    avaliar_unico(ana, [soc, fil], D, I).
test(norm_07, true(D-I == [fis2]-[indeferida(fis1, ja_cursada)])) :-
    avaliar_unico(fisica, [fis2, fis1], D, I).
test(norm_08, true(D-I == []-[indeferida(fis3, faltam([fis2]))])) :-
    avaliar_unico(calculo, [fis3], D, I).
test(norm_09, true(D-I == [bd2, eng]-[])) :-
    avaliar_unico(banco, [bd2, eng], D, I).
test(norm_10, true(D-I == []-[indeferida(prog3, faltam([prog2]))])) :-
    avaliar_unico(programacao, [prog3], D, I).
test(lim_01, true(D-I == [alg1]-[indeferida(alg1, duplicada)])) :-
    avaliar_unico(ana, [alg1, alg1], D, I).
test(lim_02, true(D-I == []-[indeferida(ed1, faltam([alg1]))])) :-
    avaliar_unico(parcial, [ed1], D, I).
test(lim_03, true(D-I == []-[indeferida(mat999, inexistente)])) :-
    avaliar_unico(ana, [mat999], D, I).
test(inv_01_vazia, [throws(error(existence_error(base_curricular, vazia),
        context(avaliar_entrada/5, 'Base de dados curricular indisponível')))]) :-
    entrada_unica([], [], [alg1], _, _).
test(inv_01_nula, [throws(error(type_error(list, null),
        context(avaliar_entrada/5, 'Base de dados curricular indisponível')))]) :-
    entrada_unica(null, [], [alg1], _, _).
test(inv_02, [throws(error(type_error(list, 123), _))]) :-
    grade_curricular(Grade), entrada_unica(Grade, 123, [alg1], _, _).

:- end_tests(casos_especificacao).

:- begin_tests(consultas_documentadas).

test(respostas, [forall(consulta(Id, Consulta, Resposta, Esperadas, _))]) :-
    findall(Resposta, consultas:call(Consulta), Obtidas),
    assertion(Id \== ''),
    assertion(Obtidas == Esperadas).

test(documentacao_executavel, [forall(consulta(Id, Consulta, Resposta, Esperadas, Explicacao))]) :-
    with_output_to(string(Texto),
        consultas:documentar_consulta(Id, Consulta, Resposta, Esperadas, Explicacao)),
    split_string(Texto, "\n", "\r", Linhas),
    once((member(Linha, Linhas), sub_string(Linha, 0, 3, _, "?- "))),
    sub_string(Linha, 3, _, 0, Codigo),
    term_string(Goal, Codigo, [variable_names(Nomes)]),
    memberchk('Resultados'=Obtidas, Nomes),
    consultas:call(Goal),
    assertion(Obtidas == Esperadas).

:- end_tests(consultas_documentadas).

:- begin_tests(invariantes).

test(historico_fixo, true(Antes == Depois)) :-
    findall(A-D, aprovado(A, D), Antes),
    avaliar_unico(ana, [alg1, alg2], [alg1], [indeferida(alg2, faltam([alg1]))]),
    findall(A-D, aprovado(A, D), Depois).
test(ordem_inversa_nao_libera_requisito, true(D-I == [alg1]-[indeferida(alg2, faltam([alg1]))])) :-
    avaliar_unico(ana, [alg2, alg1], D, I).
test(todos_faltantes, true(I == [indeferida(ed1, faltam([alg1, mat1]))])) :-
    avaliar_unico(ana, [ed1], [], I).
test(solicitacao_vazia, true(D-I == []-[])) :-
    avaliar_unico(ana, [], D, I).
test(resultado_unico, true(Respostas == [[alg2]-[indeferida(alg2, duplicada)]])) :-
    findall(D-I, avaliar_unico(maria, [alg2, alg2], D, I), Respostas).
test(precedencia_motivos, true(I == [indeferida(mat999, inexistente),
        indeferida(mat999, inexistente), indeferida(alg1, ja_cursada), indeferida(alg1, ja_cursada)])) :-
    avaliar_unico(maria, [mat999, mat999, alg1, alg1], [], I).
test(repeticao_de_indeferida, true(I == [indeferida(alg2, faltam([alg1])), indeferida(alg2, duplicada)])) :-
    avaliar_unico(ana, [alg2, alg2], [], I).
test(entradas_proprias, true(D-I == [b]-[indeferida(a, ja_cursada)])) :-
    entrada_unica([disciplina(a, []), disciplina(b, [a])], [a], [b, a], D, I).
test(nao_exige_antecedentes_indiretos, true(D-I == [prog3]-[])) :-
    grade_curricular(Grade), entrada_unica(Grade, [prog2], [prog3], D, I).
test(duas_variaveis_livres) :-
    setof(A-D, pode_matricular(A, D), Pares),
    assertion(member(joao-ed1, Pares)),
    assertion(member(maria-alg2, Pares)),
    assertion(\+ member(ana-alg2, Pares)).
test(codigo_inexistente_nao_e_enumerado) :-
    findall(D, motivo_indeferimento(ana, D, inexistente), Ds), assertion(Ds == []).
test(aluno_inexistente_relacao, [fail]) :- pode_matricular(ninguem, alg1).
test(aluno_inexistente_api, [throws(error(existence_error(aluno, ninguem), _))]) :-
    avaliar_unico(ninguem, [alg1], _, _).
test(pedido_escalar, [throws(error(type_error(list, alg1), _))]) :-
    avaliar_unico(ana, alg1, _, _).
test(pedido_nao_instanciado, [throws(error(instantiation_error, _))]) :-
    avaliar_unico(ana, [_], _, _).
test(codigo_numerico, [throws(error(type_error(atom, 123), _))]) :-
    avaliar_unico(ana, [123], _, _).
test(codigo_vazio, [throws(error(domain_error(codigo_nao_vazio, ''), _))]) :-
    avaliar_unico(ana, [''], _, _).
test(codigo_so_espacos, [throws(error(domain_error(codigo_nao_vazio, '   '), _))]) :-
    entrada_unica([disciplina('   ', [])], [], ['   '], _, _).
test(requisito_inexistente, [throws(error(existence_error(disciplina, b), _))]) :-
    entrada_unica([disciplina(a, [b])], [], [a], _, _).
test(codigos_duplicados, [throws(error(domain_error(codigos_unicos, _), _))]) :-
    entrada_unica([disciplina(a, []), disciplina(a, [])], [], [a], _, _).
test(requisitos_duplicados, [throws(error(domain_error(requisitos_unicos, _), _))]) :-
    entrada_unica([disciplina(a, []), disciplina(b, [a, a])], [], [b], _, _).
test(ciclo_direto, [throws(error(domain_error(grade_aciclica, _), _))]) :-
    entrada_unica([disciplina(a, [a])], [], [a], _, _).
test(ciclo_indireto, [throws(error(domain_error(grade_aciclica, _), _))]) :-
    entrada_unica([disciplina(a, [b]), disciplina(b, [a])], [], [a], _, _).
test(termo_invalido, [throws(error(domain_error(disciplina_com_requisitos, invalido), _))]) :-
    entrada_unica([invalido], [], [a], _, _).
test(entradas_preservadas) :-
    Grade = [disciplina(a, []), disciplina(b, [a])], Historico = [a], Pedidos = [b, b],
    entrada_unica(Grade, Historico, Pedidos, _, _),
    assertion(Grade == [disciplina(a, []), disciplina(b, [a])]),
    assertion(Historico == [a]), assertion(Pedidos == [b, b]).
test(sem_saida_no_nucleo, true(Texto == "")) :-
    with_output_to(string(Texto), avaliar_unico(ana, [alg1], _, _)).

:- end_tests(invariantes).
