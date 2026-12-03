% [P4-ETAPA-07] Relações de matrícula e validação das entradas.
:- encoding(utf8).
:- module(regras, [
    grade_curricular/1, historico/2,
    requisito_faltante/3, pode_matricular/2, motivo_indeferimento/3,
    dependencia/2, avaliar_solicitacao/4, avaliar_entrada/5
]).
:- use_module(base).
:- use_module(library(error)).
:- use_module(library(lists)).
:- use_module(library(ugraphs)).

% A tabulação evita recomputar caminhos e torna a busca transitiva finita
% mesmo se a base for editada com uma dependência cíclica por engano.
:- table dependencia/2.

grade_curricular(Grade) :-
    findall(disciplina(Codigo, Requisitos),
            (disciplina(Codigo, _),
             findall(Requisito, prerequisito(Codigo, Requisito), Requisitos)), Grade).

historico(Aluno, Historico) :-
    aluno(Aluno, _),
    findall(Disciplina, aprovado(Aluno, Disciplina), Historico).

% Relações compartilhadas pela base de fatos e pela API de entradas próprias.
disciplina_na_grade(Grade, Disciplina) :-
    member(disciplina(Disciplina, _), Grade).

requisito_pendente(Grade, Historico, Disciplina, Requisito) :-
    member(disciplina(Disciplina, Requisitos), Grade),
    member(Requisito, Requisitos),
    \+ memberchk(Requisito, Historico).

elegivel(Grade, Historico, Disciplina) :-
    disciplina_na_grade(Grade, Disciplina),
    \+ memberchk(Disciplina, Historico),
    \+ requisito_pendente(Grade, Historico, Disciplina, _).

requisito_faltante(Aluno, Disciplina, Requisito) :-
    historico(Aluno, Historico),
    grade_curricular(Grade),
    requisito_pendente(Grade, Historico, Disciplina, Requisito).

% Aluno e Disciplina podem estar livres: o motor enumera as soluções.
pode_matricular(Aluno, Disciplina) :-
    historico(Aluno, Historico),
    grade_curricular(Grade),
    elegivel(Grade, Historico, Disciplina).

motivo_indeferimento(Aluno, Disciplina, ja_cursada) :-
    aluno(Aluno, _),
    disciplina(Disciplina, _),
    aprovado(Aluno, Disciplina).
motivo_indeferimento(Aluno, Disciplina, falta_prerequisito(Requisito)) :-
    requisito_faltante(Aluno, Disciplina, Requisito),
    \+ aprovado(Aluno, Disciplina).
% O universo de códigos inexistentes não é enumerável. Informe o código.
motivo_indeferimento(Aluno, Disciplina, inexistente) :-
    aluno(Aluno, _),
    atom(Disciplina),
    \+ disciplina(Disciplina, _).

dependencia(Disciplina, Requisito) :-
    prerequisito(Disciplina, Requisito).
dependencia(Disciplina, Requisito) :-
    prerequisito(Disciplina, Intermediaria),
    dependencia(Intermediaria, Requisito).

% Consultar dependências indiretas não exige revalidá-las no histórico:
% a regra de matrícula do projeto exige as aprovações diretas.

avaliar_solicitacao(Aluno, Pedidos, Deferidas, Indeferidas) :-
    must_be(atom, Aluno),
    (aluno(Aluno, _) -> true ; existence_error(aluno, Aluno)),
    historico(Aluno, Historico),
    grade_curricular(Grade),
    avaliar_entrada(Grade, Historico, Pedidos, Deferidas, Indeferidas).

% API para usar outros dados sem assert/retract ou alterações à base.
avaliar_entrada(Grade, Historico, Pedidos, Deferidas, Indeferidas) :-
    validar_entradas(Grade, Historico, Pedidos),
    avaliar_lista(Pedidos, Grade, Historico, [], Deferidas, Indeferidas).

avaliar_lista([], _, _, _, [], []).
avaliar_lista([Codigo|Pedidos], Grade, Historico, Vistos, Deferidas, Indeferidas) :-
    decisao(Grade, Historico, Vistos, Codigo, Decisao),
    incluir_decisao(Decisao, Codigo, Deferidas, Indeferidas, OutrasDeferidas, OutrasIndeferidas),
    avaliar_lista(Pedidos, Grade, Historico, [Codigo|Vistos], OutrasDeferidas, OutrasIndeferidas).

% As cláusulas são mutuamente exclusivas; nenhuma decisão exige corte.
decisao(Grade, _, _, Codigo, indeferida(inexistente)) :-
    \+ disciplina_na_grade(Grade, Codigo).
decisao(Grade, Historico, _, Codigo, indeferida(ja_cursada)) :-
    disciplina_na_grade(Grade, Codigo),
    memberchk(Codigo, Historico).
decisao(Grade, Historico, Vistos, Codigo, indeferida(duplicada)) :-
    disciplina_na_grade(Grade, Codigo),
    \+ memberchk(Codigo, Historico),
    memberchk(Codigo, Vistos).
decisao(Grade, Historico, Vistos, Codigo, indeferida(faltam(Faltantes))) :-
    disciplina_na_grade(Grade, Codigo),
    \+ memberchk(Codigo, Historico),
    \+ memberchk(Codigo, Vistos),
    findall(Requisito, requisito_pendente(Grade, Historico, Codigo, Requisito), Faltantes),
    Faltantes = [_|_].
decisao(Grade, Historico, Vistos, Codigo, deferida) :-
    elegivel(Grade, Historico, Codigo),
    \+ memberchk(Codigo, Vistos).

incluir_decisao(deferida, Codigo, [Codigo|Ds], Is, Ds, Is).
incluir_decisao(indeferida(Motivo), Codigo, Ds, [indeferida(Codigo, Motivo)|Is], Ds, Is).

% A validação tem modos de entrada definidos. A inferência fica nas relações.
validar_entradas(Grade, Historico, Pedidos) :-
    (Grade == [] ->
        throw(error(existence_error(base_curricular, vazia),
                    context(avaliar_entrada/5, 'Base de dados curricular indisponível')))
    ; Grade == null ->
        throw(error(type_error(list, null),
                    context(avaliar_entrada/5, 'Base de dados curricular indisponível')))
    ; true),
    must_be(list, Grade),
    maplist(validar_disciplina, Grade),
    findall(Codigo, member(disciplina(Codigo, _), Grade), Codigos),
    sort(Codigos, Unicos),
    (same_length(Codigos, Unicos) -> true ; domain_error(codigos_unicos, Grade)),
    forall((member(disciplina(_, Requisitos), Grade), member(Requisito, Requisitos)),
           (memberchk(Requisito, Codigos) -> true ; existence_error(disciplina, Requisito))),
    findall(Codigo-Requisito,
            (member(disciplina(Codigo, Requisitos), Grade), member(Requisito, Requisitos)), Arestas),
    vertices_edges_to_ugraph(Codigos, Arestas, Grafo),
    (top_sort(Grafo, _) -> true ; domain_error(grade_aciclica, Grade)),
    must_be(list, Historico),
    maplist(validar_codigo, Historico),
    must_be(list, Pedidos),
    maplist(validar_codigo, Pedidos).

validar_disciplina(Termo) :-
    (nonvar(Termo), Termo = disciplina(Codigo, Requisitos) -> true
        ; domain_error(disciplina_com_requisitos, Termo)),
    validar_codigo(Codigo),
    must_be(list, Requisitos),
    maplist(validar_codigo, Requisitos),
    sort(Requisitos, Unicos),
    (same_length(Requisitos, Unicos) -> true ; domain_error(requisitos_unicos, Termo)).

validar_codigo(Codigo) :-
    must_be(atom, Codigo),
    normalize_space(atom(Conteudo), Codigo),
    (Conteudo == '' -> domain_error(codigo_nao_vazio, Codigo) ; true).
