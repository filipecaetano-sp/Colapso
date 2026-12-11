"""Fail immediately on Godot script errors instead of waiting for a hung SceneTree."""
import re
import subprocess
import sys

ERROR = re.compile(r"SCRIPT ERROR|Parse Error|Assertion failed|Failed to load script")

def main():
    if len(sys.argv) != 2:
        raise SystemExit("Usage: run_godot_test.py tests/test.gd")
    command = ["godot", "--headless", "--path", ".", "--script", sys.argv[1]]
    with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          text=True, bufsize=1, errors="replace") as child:
        try:
            for line in child.stdout:
                print(line, end="", flush=True)
                if ERROR.search(line):
                    child.terminate()
                    try:
                        child.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        child.kill()
                        child.wait()
                    return 1
            return child.wait()
        finally:
            if child.poll() is None:
                child.kill()
                child.wait()

if __name__ == "__main__":
    raise SystemExit(main())
