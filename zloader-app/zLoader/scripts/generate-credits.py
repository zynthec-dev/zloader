#!/usr/bin/env python3
"""Snapshot notices from the pinned sources; never run downloaded code.

Run after dependencies have been populated by build-unsigned.sh. Registry
archives are read in memory and verified against Cargo.lock checksums.
The committed resource is usable offline, without this script or build caches.
"""
from pathlib import Path
import concurrent.futures, hashlib, io, json, re, subprocess, tarfile, tomllib
import urllib.request, xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'zLoader/Features/Resources/Credits/OpenSourceCredits.json'
CACHE = ROOT / '.build/Settings089/credits-cache'
CACHE.mkdir(parents=True, exist_ok=True)
entries = []

def read(path):
    return (ROOT / path).read_text(errors='replace')

def git(path, *args):
    return subprocess.check_output(['git', '-C', str(ROOT / path), *args], text=True).strip()

def remote(path):
    value = git(path, 'remote', 'get-url', 'origin')
    assert value.startswith('https://github.com/'), value
    return value.removesuffix('.git')

def fetch(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'zLoader-notices/0.8.9'}), timeout=60) as response:
        return response.read()

def add(name, group, repository, revision, license_name, notices, authors=''):
    assert notices and all(text.strip() for _, text in notices), name
    entries.append(dict(id=name, name=name, group=group, repository=repository,
                        revision=revision, license=license_name, authors=authors,
                        notices=[dict(title=title, text=text) for title, text in notices]))

def notices(path, recursive=False):
    root = ROOT / path
    files = root.rglob('*') if recursive else root.iterdir()
    result = []
    for file in sorted(files):
        if not file.is_file() or '.git' in file.parts: continue
        if re.match(r'^(licen[cs]e|copying|notice|copyright)([._-].*)?$', file.name, re.I):
            text = file.read_text(errors='replace')
            if text.strip(): result.append((str(file.relative_to(root)), text))
    return result

add('zLoader / SideStore / AltStore', 'Projects', 'https://github.com/zynthec-dev/zloader',
    'SideStore baseline 0dd743f75afc358b0ba4a002feb5f19474492371', 'AGPL-3.0',
    [('License', read('LICENSE'))],
    'zynthec-dev; SideStore Team; Riley Testut, Shane Gill and the AltStore contributors; Fabian (thdev), Chris (LitRitt)')
upstream = json.loads(read('Vendor/LiveContainer/UPSTREAM.json'))
live_readme = read('Vendor/LiveContainer/README.md')
add('LiveContainer', 'Projects', upstream['repository'], upstream['revision'], 'AGPL-3.0',
    [('License', read('Vendor/LiveContainer/LICENSE')), ('Original acknowledgements', live_readme[live_readme.index('## Credits'):])],
    'Duy Tran, hugeBlack and the LiveContainer contributors')
add('litehook', 'Libraries', 'https://github.com/opa334/litehook', upstream['litehookRevision'], 'MIT', notices('Vendor/LiveContainer/litehook'), 'opa334')
add('Substrate compatibility headers', 'Libraries', upstream['repository'] + '/tree/' + upstream['revision'] + '/Resources/Frameworks/CydiaSubstrate.framework', 'LiveContainer vendored headers', 'BSD-3-Clause', notices('Vendor/LiveContainer/Resources/Frameworks/CydiaSubstrate.framework'), 'Évelyne Bélanger')
for name, url, license_name, license_url, authors in [
    ('CFastFind', 'https://github.com/pinauten/PatchfinderUtils', 'MIT', 'https://raw.githubusercontent.com/pinauten/PatchfinderUtils/master/LICENSE', 'Linus Henze'),
    ('ZSign / Feather', 'https://github.com/khcrysalis/Feather', 'GPL-3.0', 'https://raw.githubusercontent.com/khcrysalis/Feather/main/LICENSE', 'zhlynn; khcrysalis and contributors'),
    ('SideSign', 'https://github.com/SideStore/SideSign', 'GPL-3.0', 'https://www.gnu.org/licenses/gpl-3.0.txt', 'Riley Testut; SideStore and SideSign contributors')]:
    cached = CACHE / (name.replace('/', '-').replace(' ', '-') + '.txt')
    if not cached.exists(): cached.write_bytes(fetch(license_url))
    revision = git('Dependencies/SideSign', 'rev-parse', 'HEAD') if name == 'SideSign' else upstream['revision']
    texts = [('License', cached.read_text())]
    if name == 'ZSign / Feather':
        texts.append(('Installation protocol reference', 'Independent semi-local installation uses a public HTTPS manifest and a loopback IPA server, following the protocol documented by Feather (Samara and contributors). Reference: https://github.com/claration/feather/blob/31ab6de455f2a6108f6830e343dee826310c03be/Feather/Backend/Server/ServerInstaller%2BCompute.swift . No Feather source was copied for this installer.'))
    add(name, 'Libraries', url, revision, license_name, texts, authors)
add('LocalDevVPN / StosVPN transport design', 'Projects', 'https://github.com/jkcoxson/LocalDevVPN', 'Retained original transport notices', 'Original license notices',
    [(name, read('zLoader/Features/Resources/Credits/' + name + '.md')) for name in ['LocalDevVPN-License', 'LocalDevVPN-License-old']], 'Stossy11, jkcoxson and the SideStore Team')
add('Minimuxer', 'Libraries', remote('Dependencies/minimuxer'), git('Dependencies/minimuxer', 'rev-parse', 'HEAD'), 'AGPL-3.0', notices('Dependencies/minimuxer'), 'jkcoxson, SideStore and contributors')

resolved = json.loads(read('zLoader.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved'))
pins = {p['identity']: p for p in resolved['pins']}
for root in sorted((ROOT / '.build/SourcePackages/checkouts').iterdir()):
    pin = pins[root.name.lower()]
    texts = notices(root.relative_to(ROOT), recursive=True)
    assert texts, root.name
    add(root.name, 'Libraries', pin['location'].removesuffix('.git'), pin['state']['revision'], 'Original license and notices', texts)

binary_root = Path('.build/ReleasePublishing/binary-sources')
for name in ['OpenSSL', 'openssl-library', 'Unicorn', 'em_proxy', 'idevice', 'libimobiledevice-xcframework']:
    path = binary_root / name
    texts = notices(path, recursive=True)
    add(name, 'Libraries', remote(path), git(path, 'rev-parse', 'HEAD'), 'Original license and notices', texts)
for name, path in [('OpenSSL 3.3.3 (LiveContainer)', Path('.build/ReleasePublishing0800/openssl333')), ('OpenSSL framework (LiveContainer)', Path('.build/LiveContainerOpenSSL'))]:
    add(name, 'Libraries', ('https://github.com/openssl/openssl' if 'openssl333' in str(path) else upstream['opensslRepository']), git(path, 'rev-parse', 'HEAD'), 'Apache-2.0', notices(path))

# Keep all original inherited notices, including ldid, minizip,
# MarkdownAttributedString, OpenSSL/Eric Young and other historical attributions.
xml = ET.parse(ROOT / 'zLoader/Localization/Settings/Base.lproj/Settings.storyboard')
legacy = next(v for v in xml.iter('viewController') if v.get('customClass') == 'LicensesViewController')
legacy_text = next(s.text for s in legacy.iter('string') if s.get('key') == 'text')
add('Inherited AltStore / SideStore acknowledgements', 'Projects', 'https://github.com/SideStore/SideStore', 'Original bundled acknowledgements', 'Original license notices', [('Acknowledgements', legacy_text)])

# Include the locked Rust dependency sets of the embedded installer and tunnel
# library, including build dependencies. This intentionally retains notices for
# target-specific crates too, instead of guessing which platform branch linked.
packages = {}
for path in ['.build/PatchedIdevice/source/Cargo.lock', '.build/ReleasePublishing/binary-sources/em_proxy/Cargo.lock']:
    for p in tomllib.loads(read(path))['package']:
        if p.get('source', '').startswith('registry+'):
            packages[(p['name'], p['version'])] = p

def crate_notice(item):
    (name, version), p = item
    cache = CACHE / (name + '-' + version + '.json')
    if cache.exists(): return json.loads(cache.read_text())
    raw = fetch(f'https://static.crates.io/crates/{name}/{name}-{version}.crate')
    assert hashlib.sha256(raw).hexdigest() == p['checksum'], (name, version)
    texts = []
    with tarfile.open(fileobj=io.BytesIO(raw), mode='r:gz') as tar:
        metadata = tomllib.loads(tar.extractfile(name + '-' + version + '/Cargo.toml').read().decode())['package']
        for m in tar.getmembers():
            if m.isfile() and re.match(r'^(licen[cs]e|copying|notice|copyright)([._-].*)?$', Path(m.name).name, re.I):
                value = tar.extractfile(m).read().decode(errors='replace')
                if value.strip(): texts.append((m.name.split('/', 1)[-1], value))
        if not texts:
            for m in tar.getmembers():
                if m.isfile() and Path(m.name).name.lower().startswith('readme'):
                    texts.append(('Original README and license declaration', tar.extractfile(m).read().decode(errors='replace')))
                    break
    if not texts and name in ['winapi-i686-pc-windows-gnu', 'winapi-x86_64-pc-windows-gnu']:
        # Import-library crates omit the repository license files from their
        # tarball; preserve the same author's winapi-rs license notices.
        sibling = json.loads((CACHE / 'winapi-0.3.9.json').read_text())
        assert sibling['repository'] == metadata['repository']
        texts = sibling['texts']
    assert texts and (metadata.get('license') or metadata.get('license-file')), (name, version)
    result = dict(name=f'{name} {version}', repository=metadata.get('repository') or f'https://crates.io/crates/{name}/{version}',
                  version=version, license=metadata.get('license', 'Original license file'), authors=', '.join(metadata.get('authors', [])), texts=texts)
    cache.write_text(json.dumps(result, ensure_ascii=False))
    return result

with concurrent.futures.ThreadPoolExecutor(max_workers=8) as executor:
    for i, p in enumerate(executor.map(crate_notice, sorted(packages.items()))):
        add(p['name'], 'Rust Libraries', p['repository'], p['version'], p['license'], p['texts'], p['authors'])
        if i % 50 == 0: print('Rust notices:', i + 1, '/', len(packages), flush=True)

assert len({e['id'] for e in entries}) == len(entries)
OUT.write_text(json.dumps(dict(schemaVersion=1, entries=entries), ensure_ascii=False, indent=2) + '\n')
print('Wrote', len(entries), 'components and original notices to', OUT)
