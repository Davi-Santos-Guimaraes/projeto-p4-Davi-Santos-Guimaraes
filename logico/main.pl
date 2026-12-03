% [P4-ETAPA-07] Carregamento e demonstração no terminal.
:- encoding(utf8).
:- use_module(base).
:- use_module(regras).

% Sem initialization: carregar o arquivo não inicia menus nem altera fatos.
demonstrar :-
    writeln('[P4-ETAPA-07] Validador de matrícula — Prolog'),
    forall(pedido(Aluno, Pedidos), mostrar_pedido(Aluno, Pedidos)).

mostrar_pedido(Aluno, Pedidos) :-
    avaliar_solicitacao(Aluno, Pedidos, Deferidas, Indeferidas),
    format('~nAluno: ~w~nPedidos: ~w~nDeferidas: ~w~nIndeferidas: ~w~n',
           [Aluno, Pedidos, Deferidas, Indeferidas]).
