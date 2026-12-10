"""Use Google's documented HTTPS Maven Central mirror in Godot 4.6 Gradle template.
Only substitute the two upstream mavenCentral() declarations; do not alter SDK,
plugin versions, Google Maven, other repositories, TLS or integrity mechanisms.
"""
from pathlib import Path
import sys
import re
MIRROR = "https://maven-central.storage-download.googleapis.com/maven2/"
REPLACEMENT = 'maven { url "' + MIRROR + '" }'

def patch(text):
    pattern = r"(?m)^(\s*)mavenCentral\(\)[ \t]*$"
    modified, count = re.subn(pattern, lambda m: m[1] + REPLACEMENT, text)
    if count == 1 and modified.count(REPLACEMENT) == 1:
        return modified
    if count == 0 and text.count(REPLACEMENT) == 1:
        return text
    raise ValueError("Expected exactly one upstream mavenCentral() declaration")

def configure(directory):
    files = [directory / name for name in ("settings.gradle", "build.gradle")]
    patched = [(file, patch(file.read_text())) for file in files]
    for file, value in patched:
        file.write_text(value)
        print("PASS verified Maven mirror configuration:", file)
    properties = directory / "gradle.properties"
    content = properties.read_text() if properties.exists() else ""
    # Cap concurrent requests and memory; keep any existing Godot options.
    if not re.search(r"(?m)^org\.gradle\.workers\.max\s*=", content):
        properties.write_text(content.rstrip() + "\norg.gradle.workers.max=2\n")

if __name__ == "__main__":
    configure(Path(sys.argv[1]))
