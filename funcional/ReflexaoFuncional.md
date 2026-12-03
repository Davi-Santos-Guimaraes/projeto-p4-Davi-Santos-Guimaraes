# [P4-ETAPA-06] Reflexão sobre a implementação funcional

**Linguagem:** Python 3.10 ou superior.

**Problema:** Validador de Matrícula Curricular e Dependências.

## Como o raciocínio mudou

Na versão imperativa em C, o controle aparece explicitamente nos laços,
contadores, vetores e sinalizadores. Para verificar uma matrícula, o programa
procura a disciplina, percorre seus requisitos e usa uma variável como
`cumpre_requisitos` para registrar se encontrou um impedimento. O raciocínio
parte de quais variáveis precisam mudar durante a execução.

Na abordagem orientada a objetos, a organização gira em torno das entidades e
das responsabilidades que elas assumem. O estado e as operações ficam
associados aos objetos. Na versão funcional, o foco passa a ser a transformação
de grade, histórico e pedidos em resultados, sem alterar esses dados.

A pergunta deixa de ser **“Que estado devo modificar?”** e passa a ser
**“Que transformação deve ser aplicada aos dados?”**. A função de avaliação
não modifica um aluno nem acrescenta elementos a um relatório compartilhado:
ela devolve um novo `Resultado`. O processamento reúne esses valores em uma
tupla; a classificação os separa em duas novas tuplas.

Um exemplo é a detecção de duplicatas. Não existe um conjunto global em que
cada pedido é registrado por mutação. O acumulador de `reduce` contém um
`frozenset` de códigos vistos e uma tupla de decisões. A cada pedido, a função
devolve um novo acumulador. O anterior permanece válido e inalterado.

## Funções puras

Em `funcional.py`, as funções dependem dos argumentos, não consultam arquivos,
não imprimem e não modificam as entradas:

- `codigo_valido`, `congelar_grade` e `preparar_entradas` validam e representam os dados.
- `disciplina_existe`, `ja_cursada` e `obter_requisitos_faltantes` consultam os dados recebidos.
- `avaliar_disciplina` transforma uma disciplina em uma decisão.
- `processar_solicitacao` transforma os pedidos em uma tupla de decisões.
- `filtrar_deferidas`, `filtrar_indeferidas` e `separar_resultados` classificam as decisões.
- `compor` cria uma função a partir de outras funções.
- `gerar_relatorio_final` conecta preparação, avaliação e classificação.
- `formatar_linha_resultado` e `formatar_relatorio` transformam resultados em texto.

As funções de validação podem lançar `ValueError`, mas não apresentam mensagens
por conta própria. Para a mesma entrada inválida, produzem a mesma falha.
Formatar uma string também não é I/O: o efeito externo só ocorre ao imprimi-la.

## Dados imutáveis e transparência referencial

| Dado | Representação e garantia |
| --- | --- |
| Grade | `MappingProxyType` sobre uma cópia própria do dicionário |
| Pré-requisitos | Tuplas de códigos textuais |
| Histórico | `frozenset` de códigos aprovados |
| Solicitações | Tupla que preserva a ordem e as repetições |
| Decisão | `Resultado`, um `NamedTuple` |
| Relatório | `Relatorio`, um `NamedTuple` contendo duas tuplas |

O proxy impede atribuições à grade, e a cópia impede que uma alteração posterior
no dicionário ou nas listas originais modifique a grade preparada. O programa
aceita coleções mutáveis na entrada pública por conveniência, mas trabalha
internamente com suas representações imutáveis.

Com os mesmos valores de entrada, a avaliação produz resultados iguais.
Não usa relógio, aleatoriedade, contadores globais ou conteúdo de arquivos para
decidir uma matrícula. Isso permite substituir uma chamada pelo seu resultado
sem mudar o comportamento do cálculo, caracterizando transparência referencial
no núcleo. A preparação pressupõe que o chamador não altere a entrada
concorrentemente enquanto ela é copiada.

## Transformações, primeira classe e alta ordem

O fluxo de dados é:

```text
Entradas -> Validação e cópias imutáveis -> Decisões -> Classificação -> Relatório
                                                                         |
                                                              Texto -> Terminal
```

- `map` transforma itens da grade e decisões em novas representações.
- `filter` seleciona requisitos faltantes e decisões deferidas ou indeferidas.
- `reduce` transforma toda a solicitação em decisões, levando o acumulador
  imutável de um passo ao seguinte.
- `partial` fixa a grade e o histórico de `processar_solicitacao`, criando uma
  função que recebe apenas a solicitação.
- `compor(separar_resultados, avaliar)` cria a transformação
  `separar_resultados(avaliar(pedidos))`.

Esses usos demonstram funções de primeira classe: funções podem ser recebidas
como argumentos, guardadas em variáveis e devolvidas como resultado. `compor`
é uma função de alta ordem implementada no próprio projeto.

## Recursão e limites da escolha

A implementação usa uma redução funcional em vez de recursão explícita.
Python não elimina chamadas recursivas de cauda, de modo que uma função que
recorre uma vez por pedido pode falhar em lotes longos. `reduce` expressa o
acúmulo sem esse consumo da pilha; há um teste com 1.500 pedidos.

Tuplas e conjuntos imutáveis tornam os dados mais previsíveis, mas construir
uma nova tupla a cada decisão tem custo de cópia. Esta versão prioriza clareza
didática e evidência da imutabilidade, sem prometer desempenho linear para
grandes volumes. Os laços de apresentação em `main.py` e os usados nos testes
não pertencem ao núcleo de decisão.

## Funções impuras e contato com o mundo externo

`executar_demonstracao`, em `main.py`, chama `print`, escreve erros em
`sys.stderr` e devolve o código de saída usado pelo processo. Esses são os
pontos de interação com o terminal. A demonstração não lê nem grava arquivos
e está protegida por `if __name__ == "__main__"`, evitando saída durante a importação.

O executor de `unittest` também escreve o resultado dos testes no terminal.
Isso pertence à verificação, não à lógica de matrícula. A separação permite
usar o mesmo núcleo futuramente com outra interface sem reescrever as regras.

## Preservação das regras e verificação

O histórico permanece fixo durante a análise: matrícula deferida não significa
disciplina aprovada. Todos os requisitos diretos são verificados e os faltantes
são informados. Duplicatas recebem uma decisão por ocorrência, com precedência
para código inexistente e disciplina já cursada.

A suíte cobre os 15 casos da especificação e mais 11 testes de propriedades e
cenários complementares. Além das saídas, verifica que as entradas não mudam,
que a grade preparada não compartilha coleções mutáveis com a origem, que os
resultados são imutáveis e que o núcleo não imprime mensagens. Instruções de
execução e correspondência com os requisitos estão no [`README.md`](README.md).
