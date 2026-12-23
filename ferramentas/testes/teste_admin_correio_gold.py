import pathlib
import sys
import unittest
import uuid

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import admin_correio_gold as admin


class TesteAdminCorreioGold(unittest.TestCase):
    def test_pedido_valido(self):
        envio = uuid.uuid4()
        pedido = admin.montar_pedido(envio, " Christopher ", 250, "premio")
        self.assertEqual(pedido["p_envio"], str(envio))
        self.assertEqual(pedido["p_apelido"], "Christopher")
        self.assertEqual(pedido["p_gold"], 250)

    def test_recusa_valores_invalidos(self):
        for gold in (0, -1, 100001, True):
            with self.assertRaises(ValueError):
                admin.validar("Christopher", gold, "premio")
        with self.assertRaises(ValueError):
            admin.validar("", 10, "premio")
        with self.assertRaises(ValueError):
            admin.validar("Christopher", 10, "oi")

    def test_simulacao_nao_envia(self):
        self.assertEqual(admin.main(["Christopher", "10", "teste"]), 0)

    def test_confirmar_sem_cofre_recusa(self):
        self.assertEqual(
            admin.main(["Christopher", "10", "teste", "--confirmar"]), 2)


if __name__ == "__main__":
    unittest.main()
