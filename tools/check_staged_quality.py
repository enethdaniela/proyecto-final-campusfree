"""Verifica una copia del índice de Git antes de crear el commit."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def main():
    repo = Path(
        subprocess.check_output(
            ["git", "rev-parse", "--show-toplevel"], text=True
        ).strip()
    )
    clean_environment = os.environ.copy()
    git_variables = subprocess.check_output(
        ["git", "rev-parse", "--local-env-vars"], cwd=repo, text=True
    ).splitlines()
    for name in git_variables:
        clean_environment.pop(name, None)

    commands = [
        ("flutter", ["pub", "get", "--enforce-lockfile"]),
        ("dart", ["format", "--output=none", "--set-exit-if-changed", "lib", "test"]),
        ("flutter", ["analyze", "--fatal-infos", "--fatal-warnings"]),
        ("flutter", ["test"]),
    ]
    with tempfile.TemporaryDirectory(prefix="campusfree-staged-") as directory:
        snapshot = Path(directory)
        subprocess.run(
            [
                "git",
                "checkout-index",
                "--all",
                "--prefix=" + snapshot.as_posix() + "/",
            ],
            cwd=repo,
            check=True,
        )
        for tool, arguments in commands:
            executable = shutil.which(tool)
            if executable is None:
                print("Falta el comando requerido en PATH: " + tool, file=sys.stderr)
                return 1
            print("Hook · " + " ".join([tool, *arguments]), flush=True)
            result = subprocess.run(
                [executable, *arguments], cwd=snapshot, env=clean_environment
            )
            if result.returncode:
                print("Commit detenido por el hook de calidad.", file=sys.stderr)
                return result.returncode

    print("Hook · índice de Git verificado.", flush=True)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, subprocess.CalledProcessError) as error:
        print("No se pudo ejecutar el hook de calidad: " + str(error), file=sys.stderr)
        sys.exit(1)
