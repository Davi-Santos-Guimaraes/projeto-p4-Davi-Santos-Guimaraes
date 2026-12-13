# Etapa 08 — Comparação entre funcional e lógico

**Tag:** `[P4-ETAPA-08]`

**Aluno:** Davi Santos Guimarães

**Problema:** Validador de Matrícula Curricular e Dependências.

## Contexto da comparação

As duas implementações resolvem o mesmo problema: confrontar os pedidos de matrícula com a grade curricular e com o histórico de aprovações, separando disciplinas deferidas e indeferidas com seus motivos. A comparação considera o [núcleo funcional em Python](../funcional/funcional.py), a [base de fatos](../logico/base.pl) e as [regras lógicas em Prolog](../logico/regras.pl).

As regras de negócio foram preservadas: a disciplina precisa existir, não pode ter sido cursada e deve ter todos os pré-requisitos diretos cumpridos. Pedidos repetidos recebem tratamento específico. Uma matrícula deferida não modifica o histórico, pois solicitar uma disciplina não significa ter sido aprovado nela.

Para comparar as respostas, considere Maria, que possui apenas `alg1` aprovado, e os pedidos `alg2`, `ed1`, `alg1`, `alg2` e `mat999`. `alg2` exige `alg1`, enquanto `ed1` exige `alg1` e `mat1`.

| Pedido | Resultado nas duas implementações | Motivo |
| --- | --- | --- |
| Primeira ocorrência de `alg2` | Deferida | O pré-requisito foi cumprido. |
| `ed1` | Indeferida | Falta `mat1`. |
| `alg1` | Indeferida | Já cursada. |
| Segunda ocorrência de `alg2` | Indeferida | Solicitação duplicada. |
| `mat999` | Indeferida | Disciplina inexistente. |

Os resultados de negócio coincidem nesse cenário, mas o caminho usado para representá-los e obtê-los é diferente.

## 1. Representação

### Na implementação funcional

O problema é representado como uma transformação de dados de entrada em um relatório. A grade associa códigos a coleções de pré-requisitos; o histórico identifica aprovações; a solicitação preserva a ordem dos pedidos.

`preparar_entradas` valida os dados e os converte para representações imutáveis. A grade é copiada por `congelar_grade` e protegida com `MappingProxyType`; seus pré-requisitos são tuplas. O histórico se torna um `frozenset`, e os pedidos se tornam uma tupla.

Cada decisão é um `Resultado(codigo, deferido, motivo)`. O relatório é um `Relatorio(deferidas, indeferidas)`, contendo tuplas de decisões. Ambos são `NamedTuple`: registros com campos nomeados que não são modificados após a criação.

A imutabilidade depende também do conteúdo. Por isso, a implementação não apenas protege o dicionário: copia seus dados e transforma as listas internas em tuplas. As funções trabalham com valores e produzem novos valores, sem alterar a grade ou o aluno.

### Na implementação lógica

O domínio é representado por fatos e relações. Por exemplo:

```prolog
disciplina(alg2, 'Algoritmos 2').
prerequisito(alg2, alg1).
aluno(maria, 'Maria Souza').
aprovado(maria, alg1).
```

Esses fatos descrevem o que se sabe. As regras estabelecem quais condições permitem uma matrícula, e as consultas perguntam se essas condições são satisfeitas ou quais valores as satisfazem.

O código também utiliza listas e termos compostos: `grade_curricular/1` reúne disciplinas e requisitos; `historico/2` reúne aprovações; e o relatório contém termos como `indeferida(ed1, faltam([mat1]))`. Portanto, a diferença não é simplesmente “tuplas contra fatos”. No funcional, as estruturas alimentam funções de transformação; no lógico, os termos participam da unificação e da prova das relações.

## 2. Controle

### Transformações definidas pelo programador

Na solução funcional, o programador define a composição e a ordem das transformações. `gerar_relatorio_final` prepara as entradas, usa `partial` para fixar grade e histórico e compõe avaliação com classificação:

```python
avaliar = partial(
    processar_solicitacao,
    grade=grade_imutavel,
    historico=aprovacoes,
)
transformar = compor(separar_resultados, avaliar)
return transformar(pedidos)
```

`processar_solicitacao` usa `reduce` para produzir decisões. `filter` seleciona requisitos faltantes e separa deferimentos e indeferimentos. `map` transforma itens da grade e formata resultados. A função `compor` recebe funções e devolve outra função, evidenciando funções de primeira classe e de alta ordem.

Essa organização reduz a manipulação explícita de coleções mutáveis, mas não elimina todo controle escrito pelo programador. `avaliar_disciplina`, por exemplo, usa condições em uma ordem definida para estabelecer a prioridade dos motivos de rejeição.

### Relações executadas pelo mecanismo de inferência

Na solução lógica, o programador declara as condições, e o Prolog tenta satisfazê-las por unificação e resolução. A regra de elegibilidade é:

```prolog
elegivel(Grade, Historico, Disciplina) :-
    disciplina_na_grade(Grade, Disciplina),
    \+ memberchk(Disciplina, Historico),
    \+ requisito_pendente(Grade, Historico, Disciplina, _).
```

O motor procura uma disciplina na grade e tenta provar que não há aprovação anterior nem requisito pendente. `pode_matricular/2` conecta essa regra aos fatos de alunos, grade e histórico.

O controle não fica inteiramente livre de decisões do programador: a ordem dos objetivos importa, especialmente antes da negação por falha. A implementação enumera os códigos antes de testar ausências; `memberchk`, validações e condições `->` também restringem a execução. A mudança é que a busca por valores que satisfazem as relações participa da solução, em vez de ser programada como uma sequência manual de buscas para cada pergunta.

## 3. Busca

### Busca na versão funcional

O problema exige localizar disciplinas e verificar se os pré-requisitos pertencem ao histórico. A versão funcional utiliza pertencimento no mapeamento da grade e no `frozenset` de aprovações. `obter_requisitos_faltantes` filtra os requisitos, devolvendo aqueles que não estão no histórico.

O programador escolhe quais coleções consultar e como selecionar seus elementos. As estruturas de busca por código e pertencimento são diferentes de uma busca por provas lógicas. Isso não impede o paradigma funcional de representar buscas mais complexas: elas precisariam ser expressas por novas transformações.

Por exemplo, a implementação atual recebe um histórico por vez. Para descobrir todos os alunos que podem cursar `ed1`, seria necessário fornecer uma coleção de alunos e aplicar a avaliação a cada histórico, filtrando os elegíveis.

### Busca na versão lógica

O Prolog tenta alternativas e utiliza backtracking para retornar a um ponto de escolha e procurar outras respostas. A mesma relação permite perguntas distintas:

```prolog
pode_matricular(maria, alg2).
pode_matricular(maria, D).
pode_matricular(A, ed1).
pode_matricular(A, D).
```

A primeira consulta verifica um par conhecido; as seguintes podem descobrir disciplinas, alunos ou pares válidos. Isso representa uma vantagem concreta de expressividade: não é necessário criar uma regra de elegibilidade diferente para cada sentido da pergunta.

No projeto atual:

```prolog
?- setof(A, pode_matricular(A, ed1), Alunos).
Alunos = [joao].
```

`findall/3` reúne respostas em uma lista, inclusive vazia. `setof/3` ordena e elimina repetições, mas falha se não houver soluções. Nem toda consulta admite qualquer argumento livre: para perguntar por uma disciplina inexistente, o código deve ser informado, pois não é possível enumerar todos os códigos que não pertencem à grade.

## 4. Recursão

### A solução funcional usa uma dobra, sem recursão explícita

Embora a recursão seja comum na programação funcional, a versão atual de `processar_solicitacao` não chama a si mesma. Ela usa `reduce` com um acumulador composto por códigos vistos e resultados:

```python
def transformar(acumulador, codigo):
    vistos, resultados = acumulador
    resultado = avaliar_disciplina(codigo, grade, historico, vistos)
    return vistos.union((codigo,)), resultados + (resultado,)

return reduce(transformar, solicitacao, (frozenset(), ()))[1]
```

Cada aplicação produz um novo acumulador. A escolha evita uma chamada recursiva do programa para cada pedido, importante porque Python não elimina automaticamente chamadas recursivas de cauda. Existe um teste com 1.500 pedidos para verificar esse caso.

Isso não torna o processamento gratuito: concatenar uma nova tupla de resultados a cada passo envolve cópias e gera custo quadrático na acumulação. A união de conjuntos imutáveis também tem custo. A decisão privilegia clareza e imutabilidade; não demonstra superioridade de desempenho.

### A solução lógica utiliza recursão diretamente

`avaliar_lista/6` divide os pedidos em cabeça e cauda. O caso base encerra o processamento; o caso recursivo avalia o código atual, constrói as saídas por unificação e segue com os pedidos restantes:

```prolog
avaliar_lista([], _, _, _, [], []).
avaliar_lista([Codigo|Pedidos], Grade, Historico, Vistos, Deferidas, Indeferidas) :-
    decisao(Grade, Historico, Vistos, Codigo, Decisao),
    incluir_decisao(Decisao, Codigo, Deferidas, Indeferidas,
                   OutrasDeferidas, OutrasIndeferidas),
    avaliar_lista(Pedidos, Grade, Historico, [Codigo|Vistos],
                  OutrasDeferidas, OutrasIndeferidas).
```

Também há recursão em `dependencia/2`, que encontra antecedentes diretos e indiretos passando por disciplinas intermediárias. A relação usa tabulação, declarada por `:- table dependencia/2`, para reaproveitar respostas e controlar a exploração de caminhos na base finita.

Essa consulta transitiva não altera a regra de matrícula: a elegibilidade continua exigindo os pré-requisitos diretos. A implementação funcional atual não possui uma função equivalente de alcance transitivo, embora ela pudesse ser acrescentada.

## 5. Determinismo

### Resultado único na implementação funcional

Para as mesmas entradas válidas e estáveis, `avaliar_disciplina` devolve uma decisão e `gerar_relatorio_final` devolve um relatório. O histórico permanece fixo e o conjunto de vistos acompanha somente os pedidos anteriores.

O relatório pode conter várias disciplinas; isso não significa múltiplas soluções alternativas. Ele é um único valor composto. Uma entrada inválida pode gerar `ValueError`, em vez de um relatório.

### O modo da consulta define a multiplicidade no Prolog

Uma consulta fechada como `pode_matricular(maria, alg2)` verifica uma condição: pode ter sucesso ou falhar. Uma consulta com variável livre pode fornecer várias respostas:

```prolog
?- requisito_faltante(ana, ed1, R).
R = alg1 ;
R = mat1.
```

As respostas não são aleatórias. Elas decorrem dos fatos, das regras e do mecanismo de busca. Vários valores possíveis para uma variável são diferentes de resultados inconsistentes para a mesma entrada.

Já `avaliar_solicitacao/4` e `avaliar_entrada/5`, com entradas válidas instanciadas e saídas livres, produzem um único relatório. As condições de `decisao/5` são mutuamente exclusivas nesse modo, e os testes reúnem todas as respostas para exigir exatamente uma. Isso não implica ausência de pontos de escolha internos, nem que qualquer predicado Prolog seja determinístico em todos os modos.

O código não usa corte explícito `!` nas decisões de negócio. Entrada malformada pode lançar exceção, enquanto uma consulta sobre elegibilidade de aluno desconhecido pode simplesmente falhar. A negação por falha interpreta a aprovação ausente como não comprovada na base; não representa uma prova de que o aluno nunca cursou aquela matéria no mundo real.

## 6. Legibilidade

A versão funcional torna claro o caminho da informação: preparar entradas, avaliar pedidos, separar resultados e formatar o relatório. Funções como `obter_requisitos_faltantes`, `filtrar_deferidas` e `separar_resultados` permitem entender partes do processamento isoladamente. Essa organização é útil para acompanhar como o relatório foi construído.

O ponto menos imediato é a composição de abstrações: para entender `gerar_relatorio_final`, é preciso conhecer `partial`, `compor` e o acumulador de `reduce`. Uma expressão curta não é necessariamente mais fácil de ler para quem ainda não domina esses recursos.

Na versão lógica, os fatos de pré-requisito e a regra de elegibilidade ficam próximos da descrição do domínio: uma disciplina pode ser cursada quando é válida, não foi aprovada e não possui requisito pendente. As consultas abertas expressam com clareza perguntas sobre a grade e os alunos.

Por outro lado, entender por que uma consulta funciona exige conhecer unificação, modos de entrada, backtracking e negação por falha. A notação `\+`, a separação cabeça/cauda e a construção das listas podem ser menos familiares que a composição de funções para uma equipe acostumada com Python.

Assim, o funcional expressa melhor o fluxo de transformação e apresentação; o lógico expressa melhor a elegibilidade e as relações entre disciplinas. A familiaridade da equipe influencia a legibilidade das duas versões.

## 7. Manutenção

### Alterar dados e pré-requisitos

Nas duas soluções, adicionar uma disciplina ou modificar seus pré-requisitos pode ser uma mudança nos dados. Em Python, altera-se o mapeamento fornecido; em Prolog, os fatos ou a grade passada a `avaliar_entrada/5`. Uma regra de negócio nova, entretanto, exige atualizar as funções ou relações correspondentes e seus testes.

### Alterar apresentação e processamento

O funcional tem vantagem na mudança da apresentação: `formatar_linha_resultado` e `formatar_relatorio` estão separados da avaliação. É possível adaptar esse texto sem alterar a regra de elegibilidade. `main.py` concentra os efeitos de saída.

Prolog também separa as regras da demonstração em `main.pl`, mas o código atual apresenta termos estruturados diretamente. Uma interface voltada ao usuário precisaria formatar esses termos. Por outro lado, uma nova consulta sobre alunos elegíveis pode reutilizar `pode_matricular/2` sem criar outro validador.

### Preservar a prioridade das decisões

Acrescentar uma nova condição exige cuidado nas duas versões. Em Python, a posição da condição em `avaliar_disciplina` define qual motivo aparece primeiro. Em Prolog, não basta adicionar uma cláusula: é necessário impedir sobreposição com as outras para não gerar duas decisões para a mesma ocorrência. A suíte lógica verifica a unicidade da resposta do lote.

### Considerar os limites atuais da validação

Existe uma diferença concreta entre as implementações. `congelar_grade` rejeita dependência de uma disciplina consigo mesma e requisitos inexistentes, mas aceita um ciclo indireto como `a` exigir `b` e `b` exigir `a`. A validação lógica usa `top_sort` e rejeita esse ciclo.

Isso é uma diferença do código atual, não uma limitação inevitável do paradigma funcional. Uma função de validação de ciclos poderia ser acrescentada em Python. Antes de intercambiar as duas soluções, seria necessário alinhar esse contrato de entrada.

Para um fluxo de validação e emissão de relatórios mantido por uma equipe com experiência em Python, a versão funcional tende a ser mais simples de integrar e modificar. Para ampliar perguntas sobre dependências e alunos elegíveis, a versão lógica exige menos mecanismos de consulta escritos manualmente, desde que a equipe domine os cuidados operacionais do Prolog.

## 8. Expressividade

### Quando o funcional foi mais expressivo

A composição `compor(separar_resultados, avaliar)` explicita que a saída de uma transformação alimenta outra. O uso de `filter` para requisitos ausentes e classificação evita repetir a estrutura de seleção em várias partes do programa. Os registros nomeados também deixam clara a composição do relatório.

Uma única avaliação permite obter deferidas, indeferidas e sua apresentação. Para o pedido do exemplo, a API pode ser utilizada assim, em Python aberto na raiz do repositório:

```python
from funcional.funcional import gerar_relatorio_final, formatar_relatorio

grade = {
    "alg1": (),
    "alg2": ("alg1",),
    "mat1": (),
    "ed1": ("alg1", "mat1"),
}
relatorio = gerar_relatorio_final(
    ("alg2", "ed1", "alg1", "alg2", "mat999"),
    grade,
    ("alg1",),
)
print(formatar_relatorio(relatorio))
```

O resultado corresponde à tabela inicial: uma ocorrência deferida e quatro indeferidas, com os motivos de cada uma. A grade acima é um recorte suficiente para esses pedidos, e o histórico corresponde ao de Maria na base lógica.

### Quando o lógico foi mais expressivo

Uma mesma relação descreve tanto a verificação de um pedido quanto a descoberta de possibilidades. O alcance transitivo também é expresso por uma regra direta e uma regra recursiva, sem escrever manualmente uma rotina de navegação para cada pergunta.

```prolog
?- setof(R, dependencia(prog3, R), Requisitos).
Requisitos = [prog1, prog2].

?- avaliar_solicitacao(maria, [alg2, ed1, alg1, alg2, mat999], D, I).
D = [alg2],
I = [indeferida(ed1, faltam([mat1])),
     indeferida(alg1, ja_cursada),
     indeferida(alg2, duplicada),
     indeferida(mat999, inexistente)].
```

Essas consultas são feitas após carregar `logico/main.pl`. A primeira explora relações entre disciplinas; a segunda processa um lote. Não foi necessário trocar a base de conhecimento para usar a mesma modelagem com objetivos diferentes.

O contraste principal é entre expressar transformações encadeadas e expressar condições que podem ser consultadas em diferentes sentidos. As duas alternativas conseguem resolver o problema; cada uma torna determinadas perguntas mais diretas.

## 9. Conclusão

No validador de matrícula, o funcional apresentou vantagens para organizar um processamento de entrada e saída bem definido. O fluxo de composição, as estruturas imutáveis e as funções de formatação facilitam acompanhar a produção do relatório e testar transformações isoladas. Os custos incluem as cópias de estruturas, a necessidade de escrever novas transformações para perguntas adicionais e a compreensão de recursos como `partial` e `reduce`.

O lógico apresentou vantagens para representar os pré-requisitos, deduzir elegibilidade e explorar alternativas. Consultas com variáveis livres e dependências transitivas aproveitam o mecanismo de inferência e evitam criar um procedimento de busca diferente para cada pergunta. Os cuidados incluem a ordem dos objetivos, a negação por falha, o controle da multiplicidade de respostas e a confiabilidade da base de fatos.

Se a prioridade fosse receber pedidos conhecidos e produzir relatórios em um fluxo Python, eu escolheria a versão funcional. Se a prioridade fosse explorar a grade, descobrir alunos elegíveis e consultar cadeias de dependências, eu escolheria a versão lógica. A escolha também dependeria da experiência da equipe e da necessidade de integração com outros sistemas.

Portanto, a comparação não indica um vencedor universal. Ela mostra que a programação funcional organiza o problema como **transformação de dados**, enquanto a programação lógica o organiza como **relações que precisam ser satisfeitas**. Para o mesmo domínio, essas formas de pensar oferecem vantagens e dificuldades diferentes. Não foram realizados testes de carga que permitam afirmar qual solução é mais rápida em produção.

## Verificação dos exemplos e referências

Os exemplos desta análise foram executados sobre a versão atual do projeto. Também passaram os 26 testes da [suíte funcional](../funcional/test_funcional.py) e as 78 execuções de teste da [suíte lógica](../logico/testes.pl), que possui 44 definições e consultas parametrizadas. A contagem de testes, isoladamente, não demonstra que uma solução seja superior à outra.

Na raiz do repositório, os comandos de verificação são:

```powershell
python -m unittest discover -s funcional -p "test_*.py" -v
swipl -q -s logico/testes.pl -g run_tests -t halt
```

O segundo comando exige SWI-Prolog disponível no `PATH`. Para abrir as consultas interativas, use `swipl -q -s logico/main.pl`; o prefixo `?-` mostrado nos exemplos é o prompt e não precisa ser digitado.

Referências do próprio projeto:

- [Especificação do problema](../docs/especificacao.md).
- [Casos de teste independentes do paradigma](../testes/casos.md).
- [Implementação funcional](../funcional/funcional.py) e [demonstração](../funcional/main.py).
- [Base lógica](../logico/base.pl), [regras](../logico/regras.pl) e [demonstração](../logico/main.pl).
- [Consultas documentadas da Etapa 07](../logico/consultas.md).
