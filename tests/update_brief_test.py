"""Offline fixtures for bin/update-brief."""

import io
import json
import os
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch

brief = runpy.run_path(str(Path(__file__).resolve().parents[1] / "bin/update-brief"))
namespace = brief["main"].__globals__


class ScanTests(unittest.TestCase):
    def test_kernel(self):
        advisory = dict(Name="ADV-1", Type="security", Severity="Critical",
                        Description="Patched", collections=dict(packages=["kernel-core-2-1.x86_64"]))
        rows = "kernel-core|x86_64|2-1|kernel-2-1.src.rpm\nkernel-tools|x86_64|2-1|kernel-2-1.src.rpm"
        with patch.dict(namespace, run=unittest.mock.Mock(side_effect=[
                rows, rows.replace("2-1", "1-1"), json.dumps([advisory])])):
            groups, status = brief["scan"](["dnf"], "system")
            for call in namespace["run"].call_args_list:
                self.assertIn("--cacheonly", call.args)
                self.assertIn("--setopt=cachedir=/var/cache/libdnf5", call.args)
        self.assertEqual(status["dnf"]["warnings"], [])
        self.assertEqual(len(groups), 1)
        self.assertEqual(groups[0]["name"], "kernel")
        self.assertEqual(len(groups[0]["packages"]), 2)
        self.assertEqual(brief["priority"](groups[0]), 0)

    def test_apt(self):
        plan = """Remv obsolete [1]
Inst liba:amd64 [1] (2 Debian-Security:stable-security [amd64])
Inst a-tools (2 Debian:stable [amd64])"""
        records = "Package: liba\nVersion: 2\nSource: a (2)\n\nPackage: a-tools\nVersion: 2\nSource: a"
        with patch.dict(namespace, run=unittest.mock.Mock(side_effect=[plan, records])):
            groups, status = brief["scan"](["apt"])
            self.assertEqual(namespace["run"].call_args_list[0].args[:2], ("apt-get", "-s"))
        self.assertEqual(len(groups), 1)
        self.assertEqual(groups[0]["flags"], ["security pocket"])
        self.assertIsNone(groups[0]["packages"][1]["installed"])
        self.assertIn("obsolete", status["apt"]["warnings"][0])

    def test_flatpak_partial(self):
        rows = ["a/x/stable\tr\told\t1\na.Locale/x/stable\tr\tabc",
                "app/a/x/stable\tr\tnew\t2\nruntime/a.Locale/x/stable\tr\tdef"]
        with patch.dict(namespace, run=unittest.mock.Mock(side_effect=[
                *rows, brief["Failure"]("offline")])):
            groups, status = brief["scan"](["flatpak"])
            self.assertIn("--cached", namespace["run"].call_args_list[1].args)
        self.assertEqual(groups[0]["packages"][1]["installed"], "abc")
        self.assertIn("error", status["flatpak-system"])

    def test_firmware_allowlist(self):
        device = dict(Name="SSD", Version="1", Serial="hidden", DeviceId="hidden",
                      Releases=[dict(Version="2", Urgency="high", Description="<p>Fix</p>")])
        with patch.dict(namespace, run=lambda *a, **kw: json.dumps({"Devices": [device]})):
            groups = brief["firmware"]()
        self.assertNotIn("hidden", json.dumps(groups))
        self.assertEqual(groups[0]["evidence"], ["2 Fix"])


def example(name):
    g = brief["group"]("dnf", name)
    brief["add"](g, name, "1", "2")
    return g


class ModelTests(unittest.TestCase):
    def test_shared_advisory(self):
        groups = [example("one"), example("two"), example("three")]
        for g in groups[:2]:
            g["evidence"] = ["ADV-1 security"]
        groups[1]["flags"] = ["security important"]
        combined = brief["combine"](groups)
        self.assertEqual(len(combined), 2)
        self.assertEqual(len(combined[0]["packages"]), 2)
        self.assertEqual(brief["priority"](combined[0]), 1)

    @patch("urllib.request.build_opener")
    def test_openrouter(self, opener):
        answer = dict(impact="breaking", summary="Migration required", sources=[])
        content = json.dumps({"0": answer, "1": answer})
        reply = dict(choices=[dict(message=dict(content=content))])
        opener.return_value.open.return_value = io.BytesIO(json.dumps(reply).encode())
        groups = [example("a"), example("b"), example("c")]
        groups[0]["evidence"].append("Migration required")
        with patch.dict(os.environ, OPENROUTER_API_KEY="dummy"):
            brief["analyze"](groups, brief["openrouter"])
        self.assertEqual(groups[0]["analysis"]["impact"], "breaking")
        for g in groups[1:]:
            self.assertIn("analysis_error", g)
        req = opener.return_value.open.call_args.args[0]
        self.assertNotIn(b"dummy", req.data)
        self.assertEqual(req.get_header("Authorization"), "Bearer dummy")
        self.assertEqual(json.loads(req.data)["tools"][0]["parameters"]["max_uses"], 3)

    @patch("subprocess.run")
    def test_codex(self, run):
        run.return_value.returncode = 0
        run.return_value.stdout = '{"0":{"impact":"unknown","summary":"Unclear","sources":[]}}'
        brief["codex"]({})
        command = run.call_args.args[0]
        for option in ["--ephemeral", "--search", "read-only", "--ignore-user-config"]:
            self.assertIn(option, command)
        self.assertNotIn(os.getcwd(), run.call_args.kwargs["cwd"])

    def test_one_command(self):
        def reply(data):
            return json.dumps({key: dict(impact="unknown", summary="Unclear", sources=[])
                               for key in data})
        router = unittest.mock.Mock(side_effect=reply)
        codex = unittest.mock.Mock(side_effect=reply)
        groups = [example(str(i)) for i in range(17)]
        with patch.dict(namespace, scan=lambda: (groups, {"dnf": {"warnings": []}}),
                        codex=codex, openrouter=router), patch("sys.stdout", new_callable=io.StringIO), \
                patch("shutil.which", return_value="codex"), patch("sys.argv", ["update-brief"]), \
                patch.dict(os.environ, OPENROUTER_API_KEY=""):
            self.assertEqual(brief["main"](), 0)
            self.assertEqual(codex.call_count, 3)
            os.environ["OPENROUTER_API_KEY"] = "dummy"
            self.assertEqual(brief["main"](), 0)
            self.assertEqual(router.call_count, 3)
            with patch("sys.argv", ["update-brief", "--local"]):
                self.assertEqual(brief["main"](), 0)
            self.assertEqual(router.call_count, 3)
            self.assertEqual(codex.call_count, 3)


if __name__ == "__main__":
    unittest.main()
