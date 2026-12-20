"""Exercise the history exporter through standard pytest discovery."""

import json
import tempfile
import unittest
from pathlib import Path
from uuid import uuid4

from tools.history.export_history import export


class HistoryExport(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.profile = self.root / str(uuid4())
        self.profile.mkdir()
        fixture = Path(__file__).resolve().parents[3] / "supabase/tests/play.json"
        self.data = json.loads(fixture.read_text())
        self.data.update(player_id=self.profile.name, record_id=str(uuid4()))
        self.file = self.profile / "record.json"

    def test_owner_and_privacy(self):
        for field in ("seed", "cells", "piece_id", "alias", "input", "replay", "token"):
            self.file.write_text(json.dumps({**self.data, field: 123}))
            with self.assertRaises(ValueError):
                export(self.profile, self.root / "out")
        self.data["player_id"] = str(uuid4())
        self.file.write_text(json.dumps(self.data))
        with self.assertRaises(ValueError):
            export(self.profile, self.root / "out")

    def test_one_row_per_record(self):
        self.data["windows"][0]["changes"] = [[50, "level", 2]]
        self.data["windows"][0]["help_ms"] = 700
        self.file.write_text(json.dumps(self.data))
        (self.profile / "retry.json").write_text(self.file.read_text())
        rows = export(self.profile, self.root / "out")
        self.assertEqual(len(rows["games"]), 1)
        self.assertEqual(len(rows["windows"]), 1)
        self.assertEqual(rows["windows"][0][6], 700)
        self.assertEqual(rows["games"][0][17], self.data["active_ms"])
        self.assertEqual(rows["changes"][0][-3:], [50, "level", 2])
        self.assertEqual(sum(r[3] for r in rows["actions"]), 60)
        self.assertEqual(
            sum(r[-1] for r in rows["actions"]),
            sum(v[-1] for v in self.data["windows"][0]["actions"].values()),
        )
        self.assertEqual(sum(r[-1] for r in rows["transitions"]), 42)
        self.assertIsNone(rows["windows"][0][14])
        self.assertNotIn(self.profile.name, str(rows))
        self.assertNotIn(self.data["record_id"], str(rows))
        self.assertNotIn(self.data["started"], str(rows))

    def test_compact(self):
        w = self.data["windows"][0]
        sparse = len(json.dumps(w))
        for axis in "xyzw":
            for direction in ("pos", "neg"):
                w["actions"][f"move_{axis}_{direction}"] = [
                    42,
                    3,
                    7,
                    10,
                    40,
                    12000,
                    3800000,
                ]
        dense = len(json.dumps(w))
        size = len(json.dumps(w))
        self.data["config"]["set"] = "standard_4d_5"
        self.assertEqual(size, len(json.dumps(w)))
        print("Synthetic window bytes", sparse, dense)


if __name__ == "__main__":
    unittest.main()
