import unittest

from pending import summarize


class PendingTests(unittest.TestCase):
    def test_fifo(self):
        rows = [b"ignored log\n", b"CASPER_PENDING 0 1 1 5\n",
                b"CASPER_PENDING 20000000 1 2 5\n",
                b"CASPER_PENDING 30000000 -1 1 4\n",
                b"CASPER_PENDING 120000000 -1 0 4\n"]
        stats = summarize(rows, 2)
        self.assertEqual(stats["pending_peak"], 2)
        self.assertEqual(stats["arrived_behind"], 1)
        self.assertEqual(stats["wait_median_ms"], 30)
        self.assertEqual(stats["wait_p95_ms"], 100)
        self.assertEqual(stats["wait_ge_100ms"], 1)

    def test_incomplete_or_inconsistent(self):
        enter = b"CASPER_PENDING 10 1 1 5"
        for rows in ([enter], [enter, b"CASPER_PENDING 11 -1 1 4"],
                     [enter, b"CASPER_PENDING 9 -1 0 4"], [b"CASPER_PENDING 1 -1 0 0"]):
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                summarize(rows, 1)


if __name__ == "__main__":
    unittest.main()
