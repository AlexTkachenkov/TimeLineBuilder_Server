"""Rebuild the generated index pages, commit everything, and push.

One script for every machine: Windows (PowerShell / cmd), WSL, and plain
Linux/Ubuntu. It only needs Python 3 and git on the PATH.

    python  publish.py                        # Windows
    python3 publish.py                        # WSL / Ubuntu
    python3 publish.py "Add RecipeBook page"  # your own commit message
    python3 publish.py "msg" --phones         # also push to the phone servers
    python3 publish.py --dry-run              # rebuild + list changes, no commit/push
"""
import argparse
import os
import platform
import subprocess
import sys
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PHONE_REMOTES = ["phone", "j8", "J8_25052026"]
ACTIONS_URL = "https://github.com/AlexTkachenkov/TimeLineBuilder_Server/actions"

# Colours work in Windows Terminal, PowerShell 5+ and Linux terminals.
os.system("")  # enables ANSI colour codes in the classic Windows console
CYAN, YELLOW, GREEN, RED, RESET = "\033[36m", "\033[33m", "\033[32m", "\033[31m", "\033[0m"


def detect_environment() -> str:
    if sys.platform == "win32":
        return "Windows"
    if "microsoft" in platform.uname().release.lower():
        return "WSL"
    if "ANDROID_ROOT" in os.environ:
        return "Android (Termux)"
    return platform.system() or "Unix"


def step(label: str) -> None:
    print(f"\n{CYAN}== {label}{RESET}", flush=True)


def run(*cmd: str, check: bool = True) -> int:
    code = subprocess.call(cmd, cwd=ROOT)
    if check and code != 0:
        sys.exit(f"{RED}Failed: {' '.join(cmd)} (exit code {code}){RESET}")
    return code


def output(*cmd: str) -> str:
    return subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True,
                          encoding="utf-8", errors="replace").stdout


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    os.environ["PYTHONIOENCODING"] = "utf-8"  # lets the build scripts print emoji on Windows

    parser = argparse.ArgumentParser(description="Rebuild index pages, commit and push the site.")
    parser.add_argument("message", nargs="?", default="", help="commit message (default: 'Update site <date>')")
    parser.add_argument("--phones", action="store_true", help="also push to the phone servers")
    parser.add_argument("--dry-run", action="store_true", help="rebuild and list changes, but don't commit or push")
    parser.add_argument("--pause", action="store_true", help="wait for Enter at the end (for double-click / Touch Portal)")
    args = parser.parse_args()

    try:
        publish(args)
    finally:
        if args.pause:
            input("\nPress Enter to close...")


def publish(args: argparse.Namespace) -> None:
    print(f"Running on {detect_environment()} in {ROOT}")

    step("Building home page cards")
    run(sys.executable, "build_home.py")

    step("Building Archive index")
    run(sys.executable, str(Path("Archive") / "01build_index.py"))

    step("Staging changes")
    run("git", "add", "-A")
    staged = output("git", "diff", "--cached", "--name-status").strip()
    if not staged:
        print(f"\n{YELLOW}Nothing changed - nothing to commit or push.{RESET}")
        return
    print(f"\n{CYAN}Files in this commit:{RESET}")
    for line in staged.splitlines():
        print(f"  {line}")

    if args.dry_run:
        run("git", "reset", "--quiet")
        print(f"\n{YELLOW}Dry run: changes unstaged, nothing committed or pushed.{RESET}")
        return

    message = args.message or f"Update site {datetime.now():%Y-%m-%d %H:%M}"
    step(f"Committing: {message}")
    run("git", "commit", "--quiet", "-m", message)

    step("Pushing to GitHub (deploys GitHub Pages)")
    run("git", "push", "origin", "main")

    if args.phones:
        for remote in PHONE_REMOTES:
            step(f"Pushing to {remote}")
            if run("git", "push", remote, "main", check=False) != 0:
                print(f"  {YELLOW}{remote} unreachable - skipped{RESET}")

    print(f"\n{GREEN}Done. Deploy status: {ACTIONS_URL}{RESET}")


if __name__ == "__main__":
    main()
