import unittest
from tools.external_infected_contract import read_lock,validate_run,validate_manifest,FAMILIES

class ExternalInfectedContractTests(unittest.TestCase):
    def setUp(self):
        self.lock=read_lock()
        self.run={"id":self.lock["run_id"],"head_sha":self.lock["head_sha"],"head_branch":"main",
                  "path":self.lock["workflow"],"head_repository":{"full_name":self.lock["repository"]},
                  "status":"in_progress","conclusion":None}
    def test_only_pinned_success_can_release(self):
        self.assertFalse(validate_run(self.lock,self.run))
        self.run.update(status="completed",conclusion="failure")
        with self.assertRaises(AssertionError):validate_run(self.lock,self.run)
        self.run.update(conclusion="success")
        self.assertTrue(validate_run(self.lock,self.run))
        self.run["head_sha"]="0"*40
        with self.assertRaises(AssertionError):validate_run(self.lock,self.run)
    def test_old_manifest_is_not_a_valid_replacement(self):
        with self.assertRaises((AssertionError,KeyError)):
            validate_manifest({"schema":2,"actor":"quarantine_infected_v4"},self.lock)
