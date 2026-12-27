"""Check the optional toolbar measurements without opening a window."""
import contextlib
import io
import unittest

from window_frames import compare_frames, interval, validate


class TestWindowFrames(unittest.TestCase):
    def compare(self, jumps, pixels):
        with contextlib.redirect_stdout(io.StringIO()):
            return compare_frames(jumps, pixels)

    def test_address_ahead_and_page_ahead(self):
        result = self.compare([(1, 100), (2, 200)], [
            (95, 98, 2, 2),
            (105, 107, 2, 2),  # Still the previous tab, but consistent.
            (115, 118, 2, 1),
            (120, 122, 129, 1),  # High page bit means the document repainted.
            (200, 210, 130, 1),  # The boundary belongs to the second switch.
            (218, 222, 130, 2),
        ])
        self.assertEqual(result["mismatch"], [1, 1])
        self.assertEqual(result["addressMs"], [15/1e6, 18/1e6])
        self.assertEqual(result["pairedMs"], [20/1e6, 18/1e6])
        self.assertEqual(list(map(len, result["frames"])), [3, 2])

    def test_no_credit_for_a_covered_frame_or_a_late_match(self):
        result = self.compare([(1, 0), (2, 100)], [
            (5, 6, 1, 129),  # High toolbar bit means a panel is open.
            (9, 11, -1, 1),
            (10, 12, 1, 0),
            (101, 105, 129, 1),
            (108, 110, 2, 2),
        ])
        self.assertEqual(result["pairedMs"], [None, 8/1e6])
        self.assertEqual(result["eventualMs"], [101/1e6, 8/1e6])
        self.assertEqual(result["covered"], [1, 0])
        self.assertEqual(result["unreadable"], [2, 0])
        self.assertEqual(result["mismatch"], [0, 0])

    def test_no_usable_samples_cannot_pass(self):
        with self.assertRaisesRegex(AssertionError, "No paired markers"):
            self.compare([(5, 20)], [(23, 27, 0, 0)])

    def test_late_pairs_require_the_actual_destination(self):
        result = self.compare([(3, 100), (1, 200), (2, 300)], [
            (106, 110, 2, 2),    # Already visible before tab 2 was requested.
            (305, 310, 131, 3),  # Tab 3 appears two commands late.
            (314, 320, 129, 129),
            (315, 321, -1, 1),
            (319, 329, 2, 2),
        ])
        self.assertEqual(result["eventualMs"], [205/1e6, None, 19/1e6])
        self.assertEqual(result["pairedMs"], [None, None, 19/1e6])

    def test_interval_requires_toolbar_and_next_tab(self):
        args = ["keys:100", "result.json", "--toolbar", "--interval-ms=16"]
        validate(args)
        self.assertEqual(interval(args), 16)
        for invalid in [args[:2]+args[3:], ["palette-icons:100"]+args[1:], args+["--burst"],
                        args+["--interval-ms=16"], args[:-1]+["--interval-ms=x"],
                        args[:-1]+["--interval-ms=15"], args[:-1]+["--interval-ms=501"]]:
            with self.assertRaises(SystemExit):
                validate(invalid)


if __name__ == "__main__":
    unittest.main()
