"""Unit tests for summarize.py. The fixture numbers are made up to test the math; they are not results."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import summarize  # noqa: E402


def write(d, name, **kv):
    (d / name).write_text(json.dumps(kv))


class SummarizeTest(unittest.TestCase):
    def test_groups_median_and_range(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            for r, ttft in enumerate([100.0, 300.0, 200.0], 1):
                write(d, f"in2048-c8-r{r}.json", p95_ttft_ms=ttft, output_throughput=1000.0, num_prompts=10, completed=10)
            write(d, "in2048-c16-r1.json", p95_ttft_ms=500.0, output_throughput=1500.0, num_prompts=10, completed=9)
            write(d, "notes.json", ignored=True)
            groups = summarize.load(d)
            self.assertEqual(sorted(groups), [(2048, 8), (2048, 16)])
            out = summarize.summarize(groups)
            self.assertIn("| 2048 | 8 | 3 |", out)
            self.assertIn("200.0 (100.0–300.0)", out)
            self.assertTrue(out.splitlines()[-1].endswith("| 1 |"))  # 1 failed request at c16
            self.assertIn("n/a", out)  # keys not present are not guessed

    def test_cost_per_million(self):
        self.assertAlmostEqual(summarize.cost_per_million(1.0, 1000.0), 0.27777, places=4)
        self.assertIsNone(summarize.cost_per_million(1.0, 0))

    def test_cost_column(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            write(d, "in512-c1-r1.json", output_throughput=1000.0)
            self.assertIn("0.3", summarize.summarize(summarize.load(d), price=1.0))


if __name__ == "__main__":
    unittest.main()
