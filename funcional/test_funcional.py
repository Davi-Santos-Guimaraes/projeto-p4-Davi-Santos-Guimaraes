"""[P4-ETAPA-06] Testes dos requisitos, sem dependências externas.

Execute na raiz: python -m unittest discover -s funcional -p "test_*.py" -v
"""

from contextlib import redirect_stdout, redirect_stderr
from copy import deepcopy
from io import StringIO
import unittest

from funcional import (
    Resultado, congelar_grade, formatar_relatorio, gerar_relatorio_final,
    preparar_entradas, processar_solicitacao,
)


def grade_de_teste():
    return {
        "Algoritmos 1": (), "Algoritmos 2": ("Algoritmos 1",),
        "Cálculo 1": (), "Matemática Discreta": (),
        "Estruturas de Dados": ("Algoritmos 1", "Matemática Discreta"),
        "Sociologia": (), "Filosofia": (),
        "Física 1": (), "Física 2": ("Física 1",), "Física 3": ("Física 2",),
        "Banco de Dados 1": (), "Banco de Dados 2": ("Banco de Dados 1",),
        "Engenharia de Software": (),
        "Prog 1": (), "Prog 2": ("Prog 1",), "Prog 3": ("Prog 2",),
    }


class CasosDaEspecificacao(unittest.TestCase):
    def conferir(self, historico, solicitacao, deferidas, indeferidas):
        relatorio = gerar_relatorio_final(solicitacao, grade_de_teste(), historico)
        self.assertEqual(tuple(r.codigo for r in relatorio.deferidas), deferidas)
        self.assertEqual(tuple((r.codigo, r.motivo) for r in relatorio.indeferidas), indeferidas)

    def test_norm_01_historico_vazio(self):
        self.conferir((), ("Algoritmos 1",), ("Algoritmos 1",), ())

    def test_norm_02_requisito_cumprido(self):
        self.conferir(("Algoritmos 1",), ("Algoritmos 2",), ("Algoritmos 2",), ())

    def test_norm_03_requisito_faltante(self):
        self.conferir((), ("Algoritmos 2",), (),
                      (("Algoritmos 2", "Falta o(s) pré-requisito(s): Algoritmos 1"),))

    def test_norm_04_ja_cursada(self):
        self.conferir(("Cálculo 1",), ("Cálculo 1",), (),
                      (("Cálculo 1", "Disciplina já cursada"),))

    def test_norm_05_todos_requisitos(self):
        self.conferir(("Algoritmos 1", "Matemática Discreta"),
                      ("Estruturas de Dados",), ("Estruturas de Dados",), ())

    def test_norm_06_multiplas_independentes(self):
        self.conferir((), ("Sociologia", "Filosofia"), ("Sociologia", "Filosofia"), ())

    def test_norm_07_lote_misto(self):
        self.conferir(("Física 1",), ("Física 2", "Física 1"), ("Física 2",),
                      (("Física 1", "Disciplina já cursada"),))

    def test_norm_08_historico_nao_relacionado(self):
        self.conferir(("Cálculo 1",), ("Física 3",), (),
                      (("Física 3", "Falta o(s) pré-requisito(s): Física 2"),))

    def test_norm_09_lote_dependente_e_livre(self):
        self.conferir(("Banco de Dados 1",), ("Banco de Dados 2", "Engenharia de Software"),
                      ("Banco de Dados 2", "Engenharia de Software"), ())

    def test_norm_10_nao_pula_dependencia_direta(self):
        self.conferir(("Prog 1",), ("Prog 3",), (),
                      (("Prog 3", "Falta o(s) pré-requisito(s): Prog 2"),))

    def test_lim_01_solicitacao_duplicada(self):
        self.conferir((), ("Algoritmos 1", "Algoritmos 1"), ("Algoritmos 1",),
                      (("Algoritmos 1", "Solicitação duplicada no mesmo semestre"),))

    def test_lim_02_requisitos_parciais(self):
        self.conferir(("Matemática Discreta",), ("Estruturas de Dados",), (),
                      (("Estruturas de Dados", "Falta o(s) pré-requisito(s): Algoritmos 1"),))

    def test_lim_03_disciplina_inexistente(self):
        self.conferir((), ("MAT999",), (),
                      (("MAT999", "Disciplina inexistente na Grade Curricular"),))

    def test_inv_01_grade_indisponivel(self):
        for grade in (None, {}):
            with self.subTest(grade=grade):
                with self.assertRaisesRegex(ValueError, "Base de dados curricular indisponível"):
                    gerar_relatorio_final(("Algoritmos 1",), grade, ())

    def test_inv_02_historico_escalar(self):
        with self.assertRaisesRegex(ValueError, "Histórico inválido"):
            gerar_relatorio_final(("Algoritmos 1",), grade_de_teste(), 123)


class PropriedadesFuncionais(unittest.TestCase):
    def test_nao_altera_entradas_mutaveis(self):
        grade = {"A": [], "B": ["A"]}
        historico, pedidos = ["A"], ["B", "B"]
        antes = deepcopy((grade, historico, pedidos))
        gerar_relatorio_final(pedidos, grade, historico)
        self.assertEqual((grade, historico, pedidos), antes)

    def test_grade_congelada_nao_compartilha_dados_mutaveis(self):
        original = {"A": [], "B": ["A"]}
        congelada = congelar_grade(original)
        original["B"].clear()
        original["C"] = []
        self.assertEqual(congelada["B"], ("A",))
        self.assertNotIn("C", congelada)
        with self.assertRaises(TypeError):
            congelada["A"] = ("B",)
        with self.assertRaises(TypeError):
            congelada["B"][0] = "C"

    def test_relatorio_e_resultados_imutaveis(self):
        relatorio = gerar_relatorio_final(("Algoritmos 1",), grade_de_teste(), ())
        with self.assertRaises(AttributeError):
            relatorio.deferidas = ()
        with self.assertRaises(AttributeError):
            relatorio.deferidas[0].deferido = False

    def test_mesmas_entradas_mesmo_resultado_sem_saida(self):
        saida, erros = StringIO(), StringIO()
        with redirect_stdout(saida), redirect_stderr(erros):
            primeiro = gerar_relatorio_final(("Algoritmos 2",), grade_de_teste(), ("Algoritmos 1",))
            segundo = gerar_relatorio_final(("Algoritmos 2",), grade_de_teste(), ("Algoritmos 1",))
            texto = formatar_relatorio(primeiro)
        self.assertEqual(primeiro, segundo)
        self.assertIn("[DEFERIDO]   Algoritmos 2", texto)
        self.assertEqual((saida.getvalue(), erros.getvalue()), ("", ""))

    def test_pedido_nao_vira_aprovacao_em_nenhuma_ordem(self):
        for pedidos in (("Algoritmos 1", "Algoritmos 2"), ("Algoritmos 2", "Algoritmos 1")):
            with self.subTest(pedidos=pedidos):
                relatorio = gerar_relatorio_final(pedidos, grade_de_teste(), ())
                self.assertEqual(tuple(r.codigo for r in relatorio.deferidas), ("Algoritmos 1",))
                self.assertEqual(tuple(r.codigo for r in relatorio.indeferidas), ("Algoritmos 2",))

    def test_solicitacao_vazia(self):
        self.assertEqual(gerar_relatorio_final((), grade_de_teste(), ()), ((), ()))

    def test_mostra_todos_requisitos_faltantes(self):
        relatorio = gerar_relatorio_final(("Estruturas de Dados",), grade_de_teste(), ())
        self.assertEqual(relatorio.indeferidas[0].motivo,
                         "Falta o(s) pré-requisito(s): Algoritmos 1, Matemática Discreta")

    def test_ordem_e_uma_decisao_por_ocorrencia(self):
        entradas = preparar_entradas(("MAT999", "Algoritmos 1", "Algoritmos 2", "Algoritmos 1"),
                                     grade_de_teste(), ())
        resultados = processar_solicitacao(*entradas)
        self.assertEqual(tuple(r.codigo for r in resultados), entradas[0])
        self.assertEqual(tuple(r.deferido for r in resultados), (False, True, False, False))

    def test_lote_maior_que_limite_usual_de_recursao(self):
        relatorio = gerar_relatorio_final(("Algoritmos 1",) * 1500, grade_de_teste(), ())
        self.assertEqual(len(relatorio.deferidas), 1)
        self.assertEqual(len(relatorio.indeferidas), 1499)

    def test_duplicata_nao_sobrepoe_inexistencia_ou_ja_cursada(self):
        relatorio = gerar_relatorio_final(("MAT999", "MAT999", "Algoritmos 1", "Algoritmos 1"),
                                         grade_de_teste(), ("Algoritmos 1",))
        self.assertEqual(tuple(r.motivo for r in relatorio.indeferidas),
                         ("Disciplina inexistente na Grade Curricular",) * 2
                         + ("Disciplina já cursada",) * 2)

    def test_validacao_de_estruturas_e_codigos(self):
        casos = (
            (("A",), [], (), "Grade inválida"),
            (("A",), {"A": "B"}, (), "Grade inválida"),
            (("A",), {"A": ("B",)}, (), "pré-requisito inexistente"),
            (("A",), {"A": ("A",)}, (), "depende de si mesma"),
            (("A",), {"A": (), "B": ("A", "A")}, (), "duplicado"),
            (("A",), {"A": (), "B": (12,)}, (), "pré-requisito inválido"),
            (("A",), {"": ()}, (), "código de disciplina"),
            ("Algoritmos 1", grade_de_teste(), (), "Solicitação inválida"),
            (("",), grade_de_teste(), (), "Solicitação inválida"),
            ((12,), grade_de_teste(), (), "Solicitação inválida"),
            (("Algoritmos 1",), grade_de_teste(), "Algoritmos 1", "Histórico inválido"),
            (("Algoritmos 1",), grade_de_teste(), (123,), "Histórico inválido"),
        )
        for pedidos, grade, historico, mensagem in casos:
            with self.subTest(mensagem=mensagem, pedidos=pedidos):
                with self.assertRaisesRegex(ValueError, mensagem):
                    gerar_relatorio_final(pedidos, grade, historico)


if __name__ == "__main__":
    unittest.main()
