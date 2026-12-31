import unittest

from schedule import analyze


class ScheduleTests(unittest.TestCase):
    def test_overlap_and_first_finish(self):
        rows = [b"CASPER_PENDING 0 1 1 5", b"CASPER_PENDING 1000000 1 2 5",
                b"FINISH 3000000 11", b"FINISH 4000000 12",
                b"SELECT 2000000 12000000 2 0 0", b"REAP 13000000 11",
                b"REAP 14000000 12", b"CASPER_PENDING 15000000 -1 1 3",
                b"CASPER_PENDING 16000000 -1 0 4"]
        metrics = analyze(rows, 2)
        self.assertEqual(metrics["queue_ms"], 30)
        self.assertEqual(metrics["overlap_ms"], 20)
        self.assertEqual(metrics["quiet_with_finish"], 1)
        self.assertEqual(metrics["tail_ms"], 9)
        self.assertEqual(metrics["finish_reap_p95_ms"], 10)

    def test_ready_with_collectable_child(self):
        metrics = analyze([b"CASPER_PENDING 0 1 1 5", b"FINISH 1000000 1",
                           b"SELECT 2000000 3000000 1 1 1", b"REAP 4000000 1",
                           b"CASPER_PENDING 5000000 -1 0 4"], 1)
        self.assertEqual(metrics["waitable_select_ms"], 1)
        self.assertEqual(metrics["no_ready"], 0)

    def test_wrong_depth(self):
        with self.assertRaises(ValueError):
            analyze([b"CASPER_PENDING 0 1 1 5", b"SELECT 1 2 2 0 0",
                     b"CASPER_PENDING 3 -1 0 4"], 1)


if __name__ == "__main__":
    unittest.main()
