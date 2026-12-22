"""Reads a git diff and fails if an added line looks private.

Prints the file and the reason, never the value itself.
"""
import re
import subprocess
import sys

CHECKS = {
    'access token': re.compile(
        r'gh[pousr]_[A-Za-z0-9]{30,}|github_pat_\w{30,}|glpat-[\w-]{20,}|hf_[A-Za-z0-9]{25,}'
        r'|sk-(?:ant-|proj-)?[A-Za-z0-9_-]{32,}|sbp_[a-f0-9]{30,}|xox[baprs]-[\w-]{10,}'
        r'|AKIA[0-9A-Z]{16}|AIza[\w-]{35}|eyJ[\w-]{15,}\.eyJ[\w-]{10,}'),
    'private key': re.compile(r'BEGIN [A-Z ]*PRIVATE KEY'),
    'password or secret': re.compile(
        r'''(?i)(?:api[_-]?key|token|secret|passw(?:or)?d|passphrase)\w*["']?\s*[:=]\s*["']?(?![$<{*]|true|false|null)[^\s"',;]{8,}'''),
    'password in a link': re.compile(r'https?://[^/\s:@"\']+:[^/\s@"\']+@'),
    'private calendar link': re.compile(r'calendar/ical/\S+/private'),
    'email address': re.compile(r'(?i)[\w.+-]+@(?:gmail|googlemail|outlook|hotmail|live|yahoo|icloud|proton|protonmail)\.\w+'),
    'saved windows or places': re.compile(r'^\+(?:saved-windows|locations|\S*coordinates)='),
}


def main():
    email = subprocess.run(['git', 'config', 'user.email'], capture_output=True, text=True).stdout.strip()
    path, found = '', set()
    for line in sys.stdin.buffer.read().decode(errors='replace').splitlines():
        if line.startswith('+++ '):
            path = line[6:]
        elif line.startswith('+'):
            found.update((path, reason) for reason, pattern in CHECKS.items() if pattern.search(line))
            if email and email in line:
                found.add((path, 'your email address'))
    for path, reason in sorted(found):
        print(f'{path}: {reason}')
    sys.exit(1 if found else 0)


main()
