"""[P4-ETAPA-06] Demonstração no terminal; fronteira de I/O do programa.

Execute na raiz do repositório: python funcional/main.py
"""

import sys

from funcional import congelar_grade, formatar_relatorio, gerar_relatorio_final


def executar_demonstracao() -> int:
    """Cria dados de exemplo e imprime decisões; não é uma suíte de testes."""
    try:
        grade = congelar_grade({
            "Algoritmos 1": (),
            "Algoritmos 2": ("Algoritmos 1",),
            "Cálculo 1": (),
            "Matemática Discreta": (),
            "Estruturas de Dados": ("Algoritmos 1", "Matemática Discreta"),
        })
        cenarios = (
            ("Histórico vazio", (), ("Algoritmos 1", "Algoritmos 2")),
            ("Pré-requisitos cumpridos", ("Algoritmos 1", "Matemática Discreta"),
             ("Algoritmos 2", "Estruturas de Dados")),
            ("Histórico parcial e disciplina já cursada", ("Matemática Discreta",),
             ("Estruturas de Dados", "Matemática Discreta")),
            ("Duplicata e código inexistente", (), ("Algoritmos 1", "Algoritmos 1", "MAT999")),
        )
        print("[P4-ETAPA-06] Validador de matrícula — paradigma funcional")
        for titulo, historico, solicitacao in cenarios:
            print(f"\n=== {titulo} ===")
            print(f"Histórico: {historico}")
            print(f"Solicitação: {solicitacao}")
            print(formatar_relatorio(gerar_relatorio_final(solicitacao, grade, historico)))
    except ValueError as erro:
        print(f"Erro de entrada: {erro}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(executar_demonstracao())
