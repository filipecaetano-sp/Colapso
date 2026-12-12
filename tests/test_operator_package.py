import copy
import io
import json
import unittest
import zipfile
from tools.operator_contract import (OPERATOR_PATH, expected_identity, check_sources,
                                     validate_embedded_operator, validate_identity)

class OperatorPackageTests(unittest.TestCase):
    def setUp(self):
        self.expected=expected_identity()
        self.spec={**self.expected,"source_mesh_polygons":28256,"clips":{"idle":4},
                   "directions":[{"upper":{"idle":f"res://art/operator_v2_generated/military_v2_upper_{i}_idle.png"},
                                  "lower":{"idle":f"res://art/operator_v2_generated/military_v2_lower_{i}_idle.png"}}
                                 for i in range(48)]}

    def archive(self, spec, omit_texture=False):
        data=io.BytesIO()
        with zipfile.ZipFile(data,"w") as z:
            z.writestr("assets/"+OPERATOR_PATH,json.dumps(spec))
            for i,entry in enumerate(spec["directions"]):
                for layer in ("upper","lower"):
                    if omit_texture and i==0 and layer=="upper":
                        continue
                    name=entry[layer]["idle"].rsplit("/",1)[-1]
                    z.writestr(f"assets/.godot/imported/{name}-test.ctex",b"synthetic texture")
        return zipfile.ZipFile(data)

    def test_current_runtime_contract_and_archive(self):
        self.assertEqual(check_sources(),self.expected)
        with self.archive(self.spec) as z:
            self.assertEqual(validate_embedded_operator(z,self.spec,self.spec,self.expected),self.spec)

    def test_previous_skin_cannot_pass(self):
        stale=copy.deepcopy(self.spec)
        stale["skin_revision"]="omega_assault_v4"
        with self.archive(stale) as z:
            with self.assertRaisesRegex(ValueError,"skin_revision"):
                validate_embedded_operator(z,self.spec,self.spec,self.expected)
        with self.assertRaisesRegex(ValueError,"skin_revision"):
            validate_identity(stale,self.expected)

    def test_missing_boot_and_missing_atlas_rejected(self):
        bad=copy.deepcopy(self.spec)
        bad.pop("boot_profile")
        with self.assertRaisesRegex(ValueError,"boot_profile"):
            validate_identity(bad,self.expected)
        with self.archive(self.spec,omit_texture=True) as z:
            with self.assertRaisesRegex(ValueError,"Missing APK operator texture"):
                validate_embedded_operator(z,self.spec,self.spec,self.expected)

    def test_embedded_source_mismatch_rejected(self):
        bad=copy.deepcopy(self.spec)
        bad["source_mesh_polygons"]+=1
        with self.archive(bad) as z:
            with self.assertRaisesRegex(ValueError,"differs from validated source"):
                validate_embedded_operator(z,self.spec,self.spec,self.expected)
