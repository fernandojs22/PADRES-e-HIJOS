import unittest

from audit_localization import catalog_key


class CatalogKeyTests(unittest.TestCase):
    def test_nested_string_interpolation(self):
        self.assertEqual(
            catalog_key(r"Faltan \(MovementWorkspace.amount(goal.remaining, currency: goal.currency))."),
            "Faltan %@.",
        )

    def test_integer_and_unknown_interpolations(self):
        self.assertEqual(catalog_key(r"Avatar \(index + 1)"), "Avatar %lld")
        self.assertIsNone(catalog_key(r"Cuenta \(unknown.value)"))
        self.assertIsNone(catalog_key(r"Cuenta \(index + 1"))


if __name__ == "__main__":
    unittest.main()
