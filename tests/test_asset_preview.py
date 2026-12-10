import hashlib
import tempfile
import unittest
from pathlib import Path
from tools.preview_library import SELECTION, select_models

class PreviewSelection(unittest.TestCase):
    def test_exact_selection_and_integrity(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            inventory = []
            for kit, (folder, names) in SELECTION.items():
                files = []
                for name in names:
                    rel = f"3d/{folder}/{name}.glb"
                    path = root / rel
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_bytes(rel.encode())
                    files.append({"path": rel, "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
                inventory.append({"id": kit, "license": "CC0-1.0", "status": "downloaded_unreviewed",
                                  "commit": "3694c6879e487c108f55677be7dd2ca75b07cc3b", "files": files})
            rows = select_models(inventory, root)
            self.assertEqual(len(rows), 24)
            self.assertEqual(len({r["id"] for r in rows}), 24)
            self.assertTrue(all(r["status"] == "review_pending" for r in rows))
            inventory[0]["files"][0]["sha256"] = "0"*64
            with self.assertRaisesRegex(ValueError, "hash mismatch"):
                select_models(inventory, root)
            inventory[0]["status"] = "candidate"
            with self.assertRaisesRegex(ValueError, "Unverified kit"):
                select_models(inventory, root)

if __name__ == "__main__":
    unittest.main()
