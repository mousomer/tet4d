"""Exercise the actual shard-zero startup shell without Docker or secrets."""

import os
import subprocess
from pathlib import Path
from textwrap import dedent

import pytest


@pytest.mark.parametrize(
    ("error", "recover", "attempts", "success"),
    [
        ("", False, 1, True),
        ("connection reset", True, 2, True),
        ("unhealthy", False, 3, False),
        ("SQLSTATE timeout", False, 1, False),
        ("unknown", False, 1, False),
    ],
)
def test_history_stack_start(tmp_path, error, recover, attempts, success):
    workflow = Path(".github/workflows/ci.yml").read_text()
    step = workflow.split("Start disposable history database on shard zero", 1)[1]
    command = dedent(step.split("run: |", 1)[1].split("\n      - name:", 1)[0])
    fake = """
        npm() { :; }
        sleep() { :; }
        docker() { :; }
        mkdir -p "$RUNNER_TEMP/history-cli/node_modules/.bin"
        path="$RUNNER_TEMP/history-cli/node_modules/.bin/supabase"
        cat > "$path" <<'END'
        #!/bin/bash
        echo attempt >> calls
        echo "sensitive-marker $FAILURE" >&2
        [[ -z "$FAILURE" || ( "$RECOVER" == True && $(wc -l < calls) -gt 1 ) ]]
        END
        chmod +x "$path"
    """
    result = subprocess.run(
        ["bash", "-eu", "-c", dedent(fake) + command],
        cwd=tmp_path,
        env=dict(
            os.environ,
            RUNNER_TEMP=str(tmp_path),
            GITHUB_ENV="envfile",
            FAILURE=error,
            RECOVER=str(recover),
        ),
        capture_output=True,
        check=False,
        text=True,
    )
    assert (result.returncode == 0) == success
    assert (tmp_path / "envfile").exists() == success
    assert len((tmp_path / "calls").read_text().splitlines()) == attempts
    assert "sensitive-marker" not in result.stdout + result.stderr
    assert not list(tmp_path.glob("history-start.*"))
