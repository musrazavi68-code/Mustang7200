#!/usr/bin/env python3
import unittest
from diagnose_flutter_failures import classify_log


class FailureTriageTests(unittest.TestCase):
    def test_classifies_missing_method_analyzer_error(self):
        report = classify_log(
            "error • The method 'parseFeedImportText' isn't defined • "
            "lib/features/extra/extra_hub.dart:1055:18 • undefined_method"
        )
        self.assertTrue(any("missing declaration/import" in line for line in report))
        self.assertTrue(any("parseFeedImportText" in line for line in report))

    def test_classifies_assertion_mismatch_without_suggesting_auto_rewrite(self):
        report = classify_log(
            "❌ test/ludo_rules_test.dart: exact finish (failed)\n"
            "Expected: [1, 2]\n  Actual: [0, 1]"
        )
        joined = "\n".join(report)
        self.assertIn("Test assertion mismatch", joined)
        self.assertIn("do not rewrite expected values automatically", joined)

    def test_classifies_transient_dependency_failure(self):
        report = classify_log("Could not GET https://repo.example/artifact: 429 Too Many Requests")
        self.assertTrue(any("Repository/network failure" in line for line in report))

    def test_unknown_failure_is_reported_without_source_mutation(self):
        report = classify_log("Some unclassified failure")
        self.assertTrue(any("no automatic source change" in line for line in report))


if __name__ == "__main__":
    unittest.main(verbosity=2)
