"""Check public documentation, tools and rootfs inventory without printing matches."""
import re
import subprocess
import sys
from pathlib import Path, PurePosixPath


def private(name):
    p = PurePosixPath(name)
    return ('.ssh' in p.parts and p.name != '.ssh' or
            p.name.startswith(('ssh_host_', 'authorized_keys', 'known_hosts', 'id_ed25519', 'id_rsa')) or
            p.name in {'board.guard', 'lab.ip', 'e11-once.cid.sha256', 'e11-pan-result.txt', 'e11-pan-span.json'} or
            'system-connections' in p.parts and p.name not in {'system-connections', 'e11-eth0.nmconnection'})


if __name__ == '__main__':
    if sys.argv[1:] == ['--inventory']:
        files = (line.rstrip() for line in sys.stdin)
        if any(private(name) for name in files):
            raise SystemExit('Unexpected key, connection or private binding in rootfs')
        print('PASS: clean rootfs inventory')
    else:
        pattern = re.compile(rb'(?<![\d.])(?:192\.168|10\.\d{1,3}|172\.(?:1[6-9]|2\d|3[01]))\.\d{1,3}\.\d{1,3}(?![\d.])'
                             rb'|-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----|ssh-(?:ed25519|rsa) AAAA'
                             rb'|[a-z]:[/\\](?:Users|code)[/\\]|/mnt/data[/]code/', re.I)
        files = subprocess.check_output(['git', 'ls-files', '-z']).decode().split('\0')
        for name in filter(None, files):
            if private(name):
                raise SystemExit('Private file in source tree')
            if name.startswith('docs/15-fnOS-legacy/'):
                continue
            if name.endswith(('.md', '.sh', '.py', '.cmd', '.ps1', '.yml', '.nmconnection')):
                if pattern.search(Path(name).read_bytes()):
                    raise SystemExit('Review private reference in ' + name)
        print('PASS: public references')
