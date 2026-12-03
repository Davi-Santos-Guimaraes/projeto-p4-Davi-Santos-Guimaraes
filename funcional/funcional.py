"""[P4-ETAPA-06] Núcleo funcional do validador de matrícula (Python 3.10+).

Este módulo não lê arquivos, não imprime e não altera as entradas recebidas.
"""

from collections.abc import Callable, Mapping
from functools import partial, reduce
from types import MappingProxyType
from typing import NamedTuple


class Resultado(NamedTuple):
    codigo: str
    deferido: bool
    motivo: str


GradeCurricular = Mapping[str, tuple[str, ...]]
HistoricoAluno = frozenset[str]
SolicitacaoMatricula = tuple[str, ...]
Resultados = tuple[Resultado, ...]


class Relatorio(NamedTuple):
    deferidas: Resultados
    indeferidas: Resultados


def codigo_valido(codigo: object) -> bool:
    """Códigos são textos não vazios; não há normalização silenciosa."""
    return isinstance(codigo, str) and bool(codigo.strip())


def congelar_grade(grade: Mapping) -> GradeCurricular:
    """Valida e copia a grade para uma estrutura somente de leitura.

    A cópia é importante: proteger apenas o dicionário original com um proxy
    ainda permitiria que o chamador alterasse o conteúdo por outra referência.
    """
    if grade is None or (isinstance(grade, Mapping) and not grade):
        raise ValueError("Base de dados curricular indisponível")
    if not isinstance(grade, Mapping):
        raise ValueError("Grade inválida: informe um mapeamento de disciplinas")

    def congelar_item(item: tuple) -> tuple[str, tuple[str, ...]]:
        codigo, requisitos = item
        if not codigo_valido(codigo):
            raise ValueError("Grade inválida: código de disciplina vazio ou não textual")
        if not isinstance(requisitos, (tuple, list)):
            raise ValueError(f"Grade inválida: pré-requisitos de {codigo} devem ser uma lista ou tupla")
        if not all(map(codigo_valido, requisitos)):
            raise ValueError(f"Grade inválida: pré-requisito inválido em {codigo}")
        if len(set(requisitos)) != len(requisitos):
            raise ValueError(f"Grade inválida: pré-requisito duplicado em {codigo}")
        if codigo in requisitos:
            raise ValueError(f"Grade inválida: {codigo} depende de si mesma")
        if any(map(lambda requisito: requisito not in grade, requisitos)):
            raise ValueError(f"Grade inválida: pré-requisito inexistente em {codigo}")
        return codigo, tuple(requisitos)

    return MappingProxyType(dict(map(congelar_item, grade.items())))


def preparar_entradas(solicitacao, grade, historico):
    """Valida a fronteira da API e devolve cópias imutáveis dos dados."""
    grade_imutavel = congelar_grade(grade)
    if not isinstance(historico, (list, tuple, set, frozenset)):
        raise ValueError("Histórico inválido: informe uma coleção de códigos")
    if not all(map(codigo_valido, historico)):
        raise ValueError("Histórico inválido: os códigos devem ser textos não vazios")
    if not isinstance(solicitacao, (list, tuple)):
        raise ValueError("Solicitação inválida: informe uma lista ou tupla de códigos")
    if not all(map(codigo_valido, solicitacao)):
        raise ValueError("Solicitação inválida: os códigos devem ser textos não vazios")
    return tuple(solicitacao), grade_imutavel, frozenset(historico)


def disciplina_existe(codigo: str, grade: GradeCurricular) -> bool:
    return codigo in grade


def ja_cursada(codigo: str, historico: HistoricoAluno) -> bool:
    return codigo in historico


def obter_requisitos_faltantes(
    codigo: str, grade: GradeCurricular, historico: HistoricoAluno
) -> tuple[str, ...]:
    return tuple(filter(lambda requisito: requisito not in historico, grade[codigo]))


def avaliar_disciplina(
    codigo: str,
    grade: GradeCurricular,
    historico: HistoricoAluno,
    processadas_anteriormente: frozenset[str] = frozenset(),
) -> Resultado:
    """Recebe dados já validados; retorna uma decisão sem mudar o histórico."""
    if not disciplina_existe(codigo, grade):
        return Resultado(codigo, False, "Disciplina inexistente na Grade Curricular")
    if ja_cursada(codigo, historico):
        return Resultado(codigo, False, "Disciplina já cursada")
    if codigo in processadas_anteriormente:
        return Resultado(codigo, False, "Solicitação duplicada no mesmo semestre")
    faltantes = obter_requisitos_faltantes(codigo, grade, historico)
    if faltantes:
        return Resultado(codigo, False, f"Falta o(s) pré-requisito(s): {', '.join(faltantes)}")
    return Resultado(codigo, True, "Pré-requisitos satisfeitos")


def processar_solicitacao(
    solicitacao: SolicitacaoMatricula,
    grade: GradeCurricular,
    historico: HistoricoAluno,
) -> Resultados:
    """Dobra a solicitação com reduce e um acumulador imutável.

    Entradas devem estar preparadas por preparar_entradas. Cada passo produz
    um novo par (vistos, resultados), sem acrescentar aprovações ao histórico.
    """
    def transformar(acumulador, codigo):
        vistos, resultados = acumulador
        resultado = avaliar_disciplina(codigo, grade, historico, vistos)
        return vistos.union((codigo,)), resultados + (resultado,)

    return reduce(transformar, solicitacao, (frozenset(), ()))[1]


def filtrar_deferidas(resultados: Resultados) -> Resultados:
    return tuple(filter(lambda resultado: resultado.deferido, resultados))


def filtrar_indeferidas(resultados: Resultados) -> Resultados:
    return tuple(filter(lambda resultado: not resultado.deferido, resultados))


def separar_resultados(resultados: Resultados) -> Relatorio:
    return Relatorio(filtrar_deferidas(resultados), filtrar_indeferidas(resultados))


def compor(depois: Callable, antes: Callable) -> Callable:
    """Retorna a composição depois(antes(valor)); recebe e devolve funções."""
    return lambda valor: depois(antes(valor))


def gerar_relatorio_final(solicitacao, grade, historico) -> Relatorio:
    """API pública: valida as entradas e compõe avaliação com classificação."""
    pedidos, grade_imutavel, aprovacoes = preparar_entradas(solicitacao, grade, historico)
    avaliar = partial(processar_solicitacao, grade=grade_imutavel, historico=aprovacoes)
    transformar = compor(separar_resultados, avaliar)
    return transformar(pedidos)


def formatar_linha_resultado(resultado: Resultado) -> str:
    """Formatação pura: criar uma string não é uma operação de saída."""
    if resultado.deferido:
        return f"  [DEFERIDO]   {resultado.codigo}"
    return f"  [INDEFERIDO] {resultado.codigo} -> Motivo: {resultado.motivo}"


def formatar_relatorio(relatorio: Relatorio) -> str:
    """Transforma o relatório em texto; a impressão pertence ao módulo main."""
    deferidas = tuple(map(formatar_linha_resultado, relatorio.deferidas)) or ("  (Nenhuma)",)
    indeferidas = tuple(map(formatar_linha_resultado, relatorio.indeferidas)) or ("  (Nenhuma)",)
    return "\n".join(("Disciplinas Deferidas:", *deferidas,
                      "Disciplinas Indeferidas:", *indeferidas))
