"""Execute reviewed, synthetic checks. No backend, tenant credential or apply."""

import argparse
import hashlib
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

import hcl2

ROOT = Path(__file__).resolve().parents[1]
SUITES = {
    "bootstrap": ("bootstrap",),
    "foundation": ("foundation", "identity", "control-network", "evidence", "services"),
    "run": ("run", "run-network", "run-compute"),
}
PYTHON_SUITES = {
    "policy": ("admission", "authority"),
    "containment": ("boundary", "broker", "monitor", "receiver"),
    "qualification": ("coverage", "enrollment", "live_guard", "profile", "safety"),
}
MANIFEST = ROOT / "tests" / "reviewed-plans.json"


def check_plan(source):
    parsed = hcl2.loads(source)
    runs = parsed.get("run", [])
    if not runs or any(body.get("command") != "${plan}" for run in runs for body in run.values()):
        raise ValueError("every native suite must have runs with explicit command = plan")
    providers = parsed.get("provider", [])
    if len(providers) != 1 or "aws" not in providers[0]:
        raise ValueError("one offline AWS test provider required")
    aws = providers[0]["aws"]
    if aws.get("access_key") != "offline" or aws.get("secret_key") != "offline" or not all(
        aws.get(key) is True for key in (
            "skip_credentials_validation", "skip_requesting_account_id", "skip_metadata_api_check"
        )
    ):
        raise ValueError("unsafe provider configuration")


def preflight(infra, reviewed):
    expected = {f"{root}/tests/{name}.tftest.hcl" for root, names in SUITES.items() for name in names}
    found = {str(p.relative_to(infra)) for p in infra.rglob("*") if
             p.name.endswith((".tftest.hcl", ".tftest.json", ".tofutest.hcl", ".tofutest.json"))}
    if not expected or found != expected or set(reviewed) != expected:
        raise ValueError(f"missing or unexpected suites: {expected ^ found | expected ^ set(reviewed)}")
    for name in sorted(expected):
        content = (infra / name).read_bytes()
        check_plan(content.decode())
        if hashlib.sha256(content).hexdigest() != reviewed[name]:
            raise ValueError(f"unreviewed suite: {name}")


def native(selected):
    with tempfile.TemporaryDirectory() as temp:
        base = Path(temp)
        infra = base / "infra"
        # Never copy state, local variables, backend overrides or initialized providers.
        for path in (ROOT / "infra").rglob("*"):
            if ".terraform" in path.parts or not path.is_file():
                continue
            if path.name.endswith((".tf", ".tf.json")) and (path.name.startswith("override.") or "_override." in path.name):
                continue
            if path.name in ("idp.xml", "foundation.json", ".terraform.lock.hcl") or path.name.endswith(
                (".tf", ".tf.json", ".tftest.hcl", ".tofutest.hcl", ".tftest.json", ".tofutest.json")
            ):
                dest = base / path.relative_to(ROOT)
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(path, dest)
        preflight(infra, json.loads(MANIFEST.read_text()))
        cache = Path(os.environ.get("TF_PLUGIN_CACHE_DIR", base / "cache")).resolve()
        cache.mkdir(exist_ok=True)
        env = dict(PATH=os.environ["PATH"], HOME=temp, TF_PLUGIN_CACHE_DIR=str(cache),
                   AWS_EC2_METADATA_DISABLED="true", TF_IN_AUTOMATION="1", CHECKPOINT_DISABLE="1")

        def run(directory, *args):
            result = subprocess.run(["tofu", *args], cwd=directory, env=env, timeout=240,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            print(result.stdout, flush=True)
            result.check_returncode()
            if args[0] == "test" and not re.search(r"\b[1-9][0-9]* passed, 0 failed", result.stdout):
                raise ValueError("missing plan test results")

        run(base, "fmt", "-check", "-recursive", "infra")
        for root, names in SUITES.items():
            if selected and selected not in names:
                continue
            work = infra / root
            run(work, "init", "-backend=false", "-input=false", "-lockfile=readonly")
            run(work, "validate")
            for name in names:
                if not selected or selected == name:
                    run(work, "test", f"-filter=tests/{name}.tftest.hcl")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--suite", choices=[*PYTHON_SUITES, *sum(SUITES.values(), ())])
    args = parser.parse_args()
    tests = unittest.TestSuite()
    for name, modules in PYTHON_SUITES.items():
        if not args.suite or args.suite == name:
            for module in modules:
                if not (ROOT / "tests" / name / f"test_{module}.py").is_file():
                    parser.error(f"missing suite {name}/{module}")
            suite = unittest.defaultTestLoader.discover(str(ROOT / "tests" / name), top_level_dir=str(ROOT))
            if not suite.countTestCases():
                parser.error(f"no tests in {name}")
            tests.addTests(suite)
    if tests.countTestCases():
        result = unittest.TextTestRunner(verbosity=2).run(tests)
        if not result.wasSuccessful() or result.skipped:
            raise SystemExit(1)
    if args.suite not in PYTHON_SUITES:
        native(args.suite)


if __name__ == "__main__":
    main()
