"""Exercise stage boundaries using fake tools; no network or wallet state."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parents[1]

class JourneyTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / 'scripts').mkdir()
        shutil.copy(SOURCE / 'scripts/journey.sh', self.root / 'scripts')
        shutil.copy(SOURCE / 'scripts/check-node.sh', self.root / 'scripts')
        shutil.copy(SOURCE / 'setup.sh', self.root)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        self.log = self.root / 'calls'
        self.env = dict(os.environ, PATH=f'{self.bin}:/usr/bin:/bin', CALLS=str(self.log))
        for d in ['project-template/integration/src/bin', 'frontend-template/node_modules',
                  'project-template/contracts/counter-account',
                  'project-template/contracts/increment-note']:
            (self.root / d).mkdir(parents=True)
        (self.root / 'project-template/integration/src/bin/assemble.rs').touch()
        for name in ['counter-account', 'increment-note']:
            source = name.replace('-', '_') + '.masm'
            (self.root / 'project-template/contracts' / name / source).touch()
        for name in ['cargo', 'rustup', 'yarn', 'node', 'git']:
            self.tool(name)
        self.tool('rustc', 'echo "rustc 1.100.1 (test)"')

    def tool(self, name, body='exit 0'):
        path = self.bin / name
        path.write_text(f'#!/bin/bash\nprintf "%s:%s:%s\\n" "$PWD" "{name}" "$*" >> "$CALLS"\n{body}\n')
        path.chmod(0o755)

    def run_stage(self, stage):
        return subprocess.run(['/bin/bash', str(self.root / 'scripts/journey.sh'), stage],
                              env=self.env, capture_output=True, text=True)

    def test_contracts_use_integration_directory_and_locked_resolution(self):
        self.assertEqual(self.run_stage('contracts').returncode, 0)
        self.assertIn('project-template/integration:cargo:test -p integration --release --locked', self.log.read_text())

    def test_doctor_checks_both_source_pins_and_requires_masm(self):
        self.tool('node', 'echo v20.20.2')
        self.tool('yarn', 'echo 1.22.22')
        project = '992b19fac4ac0b27874e8dad2be6d0eb8eec5a69'
        frontend = 'b7853f8a2f0d7b0807d339fa00757c8e14610c1f'
        for first, second, result in [(project, frontend, 0), ('other', frontend, 1),
                                     (project, 'other', 1)]:
            self.tool('git', f'if [[ "$2" == project-template ]]; then echo {first}; else echo {second}; fi')
            self.assertEqual(self.run_stage('doctor').returncode, result)
        self.tool('git', f'if [[ "$2" == project-template ]]; then echo {project}; else echo {frontend}; fi')
        (self.root / 'project-template/contracts/increment-note/increment_note.masm').unlink()
        self.assertIn('Missing', self.run_stage('doctor').stderr)

    def test_explicit_testnet_flag_reaches_host(self):
        self.env['MIDEN_ALLOW_TESTNET'] = '1'
        self.assertEqual(self.run_stage('testnet').returncode, 0)
        self.assertIn('integration:cargo:run --bin increment_count --release --locked -- --testnet', self.log.read_text())

    def test_node_versions_for_locked_frontend(self):
        for version, supported in [('18.20.8', False), ('20.18.1', False), ('20.19.0', True),
                                   ('22.11.0', False), ('22.12.0', True), ('24.0.0', True),
                                   ('26.12.0', False)]:
            self.tool('node', f'echo v{version}')
            result = subprocess.run(['/bin/bash', str(self.root / 'scripts/check-node.sh')],
                                    env=self.env, capture_output=True, text=True)
            self.assertEqual(result.returncode == 0, supported, version)

    def test_testnet_requires_explicit_opt_in(self):
        result = self.run_stage('testnet')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('MIDEN_ALLOW_TESTNET=1', result.stderr)
        self.assertFalse(self.log.exists())

    def test_failed_contract_stage_propagates(self):
        self.tool('cargo', 'exit 7')
        self.assertEqual(self.run_stage('contracts').returncode, 7)

    def test_missing_artifacts_fail_before_handoff(self):
        self.assertNotEqual(self.run_stage('artifacts').returncode, 0)

    def test_artifacts_validate_all_inputs_before_copying(self):
        package_dir = self.root / 'frontend-template/public/packages'
        package_dir.mkdir(parents=True)
        source = self.root / 'project-template/contracts/target/counter-account.masp'
        source.parent.mkdir(parents=True)
        source.write_bytes(b'counter')
        self.assertNotEqual(self.run_stage('artifacts').returncode, 0)
        self.assertFalse((package_dir / 'counter-account.masp').exists())
        (source.parent / 'increment-note.masp').write_bytes(b'note')
        self.assertEqual(self.run_stage('artifacts').returncode, 0)
        self.assertEqual((package_dir / 'counter-account.masp').read_bytes(), b'counter')
        self.assertEqual((package_dir / 'increment-note.masp').read_bytes(), b'note')

    def test_local_validator_requires_explicit_stage_opt_in(self):
        result = self.run_stage('local')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('MIDEN_ALLOW_LOCAL=1', result.stderr)
        self.assertFalse(self.log.exists())

    def test_setup_rejects_wrong_host_toolchain(self):
        self.tool('rustc', 'echo "rustc 1.99.0 (test)"')
        result = subprocess.run(['/bin/bash', str(self.root / 'setup.sh')], env=self.env,
                                capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('expected the project\'s Rust 1.100.1', result.stderr)
        self.assertNotIn('cargo:run', self.log.read_text())

    def test_setup_reports_failed_sdk_context_sync(self):
        self.tool('node', 'echo v20.20.2')
        self.tool('yarn', 'if [[ "$1" == --version ]]; then echo 1.22.22; elif [[ "$1" == miden-skills ]]; then exit 5; fi')
        result = subprocess.run(['/bin/bash', str(self.root / 'setup.sh')], env=self.env,
                                capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('SDK context sync failed', result.stderr)

    def test_setup_assembles_both_packages_and_locks_frontend(self):
        self.tool('node', 'echo v20.20.2')
        self.tool('yarn', 'if [[ "$1" == --version ]]; then echo 1.22.22; fi')
        result = subprocess.run(['/bin/bash', str(self.root / 'setup.sh')], env=self.env,
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.log.read_text()
        self.assertIn('project-template:rustc:--version', calls)
        self.assertNotIn('install stable', calls)
        self.assertIn('yarn:install --frozen-lockfile', calls)
        self.assertIn('project-template:cargo:run --release --locked --bin assemble', calls)

if __name__ == '__main__':
    unittest.main()
