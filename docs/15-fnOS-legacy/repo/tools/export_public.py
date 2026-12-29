"""Build the reviewed documentation and voice source subset without device data."""
from pathlib import Path
import hashlib
import re
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
REPORT = 'docs/2026-12-16-e11-studio.md'
REPORT_IMAGES = ['docs/preview/' + name for name in (
    'Xiaofei-motion.gif', 'E11-moods.png', 'Studio-home.png',
    'Studio-chat.png', 'Studio-voice.png', 'Studio-display.png')]
FILES = [
    REPORT, 'README.md', 'INDEX.md', 'AGENTS.md', 'THIRD-PARTY-NOTICES.md', 'docs/STATUS.md', 'docs/BASELINE.md',
    'docs/STUDIO.md', 'docs/DEPLOY.md', 'docs/VOICE.md', 'docs/ROADMAP.md', 'tools/export_public.py',
    '.gitattributes', '.gitignore', 'E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md',
]
FILES.extend('wake57/' + f for f in
             'wake.py keywords.txt audio.conf panel.conf pcm-wrapper start.sh stop.sh'.split())
FILES.extend('talk57/' + f for f in
             'wakeup.py talk.py voice.py bridge.py nasctl.py prepare.sh activate.sh resume.sh rollback.sh test.sh'.split())


def checked(name, allowed=None):
    path = ROOT / name
    if path.resolve() != path.absolute() or path.stat().st_size > 512000:
        raise ValueError(name)
    data = path.read_bytes().replace(b'\r\n', b'\n')
    text = data.decode('utf8')
    if name == 'docs/STATUS.md':
        if '## 下一位接手时' not in text:
            raise ValueError('Review status headings')
        text = text.split('## 下一位接手时')[0].rstrip() + '\n\n## 下一位接手时\n\n先核对样机版本与验证范围，具体开发顺序见路线图。\n'
        if allowed is not None:
            text += '\n## 公开里程碑\n\n详见[成果索引](../INDEX.md)。本份公开摘要省略内部现场日志。\n'
        data = text.encode()
    if re.search(r'192\.168\.\d+\.\d+|sk-[a-zA-Z0-9._-]{12,}|BEGIN [A-Z ]*PRIVATE KEY', text):
        raise ValueError('Review private data in ' + name)
    if name.endswith('.py'):
        compile(text, name, 'exec')
    if name.endswith('.md'):
        for link in re.findall(r'\]\(([^)]+)\)', text):
            target = link.split('#')[0]
            if target and '://' not in target:
                dest = (path.parent / target).resolve().relative_to(ROOT).as_posix()
                if dest not in (FILES + REPORT_IMAGES if allowed is None else allowed) and not (ROOT / dest).exists():
                    raise ValueError((name, link))
    return data


def main():
    review = '--review' in sys.argv
    report = '--report' in sys.argv
    if report and review:
        raise ValueError('Choose --report or --review')
    previews = list(REPORT_IMAGES)
    if report:
        content = {REPORT: checked(REPORT, set(previews))}
        filename = 'E11-Studio-2026-12-16-illustrated.zip'
    elif review:
        import build_studio
        names = set(FILES) | {'INDEX.md','tools/build_studio.py','panel-tests/fresh-install.py',
                              'panel-tests/setup-ui.cjs','panel-tests/studio-smoke.py'}
        content = {'e11studio/'+n:b for n,b in build_studio.source()}
        previews += ['docs/preview/Studio-setup.png','docs/preview/Studio-ready.png']
        allowed = names | set(content) | set(previews)
        content.update({n:checked(n,allowed) for n in names})
        filename = f'E11-Repository-{build_studio.VERSION}-review.zip'
    else:
        content = {name: checked(name) for name in FILES}
        filename = 'E11-docs-voice.zip'
    for n in previews:
        path = ROOT / n
        if path.is_symlink() or path.resolve() != path.absolute() or path.stat().st_size > 4_000_000:
            raise ValueError(n)
        data = path.read_bytes()
        if not data.startswith({'.gif': b'GIF89a', '.png': b'\x89PNG\r\n\x1a\n'}[path.suffix]):
            raise ValueError(n)
        content[n] = data
    if not report:
        digest = hashlib.sha256(content['wake57/wake.py']).hexdigest().encode()
        if any(digest not in content[p] for p in ('talk57/activate.sh', 'docs/VOICE.md')):
            raise ValueError('wake.py hash mismatch')
    target = ROOT / 'dist' / filename
    target.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(target, 'w') as z:
        for name, data in sorted(content.items()):
            info = zipfile.ZipInfo(name)
            info.create_system = 3
            info.external_attr = (0o100755 if name.startswith(('e11studio/cmd/', 'e11studio/app/bin/')) else 0o100644) << 16
            z.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(target) as z:
        if z.testzip() or sorted(z.namelist()) != sorted(content):
            raise ValueError('invalid export')
    print(target, len(content), 'files', hashlib.sha256(target.read_bytes()).hexdigest())


if __name__ == '__main__':
    main()
