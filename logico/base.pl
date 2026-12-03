% [P4-ETAPA-07] Fatos do domínio. Códigos são átomos Prolog.
:- encoding(utf8).
:- module(base, [disciplina/2, prerequisito/2, aluno/2, aprovado/2, pedido/2]).

disciplina(alg1, 'Algoritmos 1').
disciplina(alg2, 'Algoritmos 2').
disciplina(cal1, 'Cálculo 1').
disciplina(mat1, 'Matemática Discreta').
disciplina(ed1, 'Estruturas de Dados').
disciplina(soc, 'Sociologia').
disciplina(fil, 'Filosofia').
disciplina(fis1, 'Física 1').
disciplina(fis2, 'Física 2').
disciplina(fis3, 'Física 3').
disciplina(bd1, 'Banco de Dados 1').
disciplina(bd2, 'Banco de Dados 2').
disciplina(eng, 'Engenharia de Software').
disciplina(prog1, 'Prog 1').
disciplina(prog2, 'Prog 2').
disciplina(prog3, 'Prog 3').

prerequisito(alg2, alg1).
prerequisito(ed1, alg1).
prerequisito(ed1, mat1).
prerequisito(fis2, fis1).
prerequisito(fis3, fis2).
prerequisito(bd2, bd1).
prerequisito(prog2, prog1).
prerequisito(prog3, prog2).

aluno(joao, 'João Silva').
aluno(maria, 'Maria Souza').
aluno(ana, 'Ana').
aluno(parcial, 'Aluno com Matemática Discreta').
aluno(calculo, 'Aluno com Cálculo 1').
aluno(fisica, 'Aluno com Física 1').
aluno(banco, 'Aluno com Banco de Dados 1').
aluno(programacao, 'Aluno com Prog 1').

aprovado(joao, alg1).
aprovado(joao, mat1).
aprovado(joao, alg2).
aprovado(maria, alg1).
aprovado(parcial, mat1).
aprovado(calculo, cal1).
aprovado(fisica, fis1).
aprovado(banco, bd1).
aprovado(programacao, prog1).

% Pedidos são dados independentes das aprovações.
pedido(ana, [alg1, alg2, alg1, mat999]).
pedido(maria, [alg2, ed1, alg1]).
pedido(joao, [ed1, alg2]).
