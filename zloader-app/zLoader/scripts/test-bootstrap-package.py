"""Verify real external/full IPA layout and dormant-provider identity/version integrity."""
import json
import hashlib
import io
from pathlib import Path
import plistlib
import subprocess
import tempfile
import zipfile

root = Path(__file__).resolve().parents[2]
for internal in [False]:
    ipa = root / 'outputs' / 'zLoader-resignable.ipa'
    with zipfile.ZipFile(ipa) as archive:
        assert archive.testzip() is None
        assert any('/PlugIns/zLoaderTunnel.appex/' in name for name in archive.namelist()) == internal
        info = plistlib.loads(archive.read('Payload/zLoader.app/Info.plist'))
        assert 'Payload/zLoader.app/PlugIns/zLoaderWidget.appex/Info.plist' in archive.namelist()
        for name in ['LiveProcess', 'LaunchAppExtension', 'ShareExtension']:
            child = plistlib.loads(archive.read('Payload/zLoader.app/PlugIns/' + name + '.appex/Info.plist'))
            assert child['CFBundleIdentifier'] == info['CFBundleIdentifier'] + '.' + name
            assert child['CFBundleShortVersionString'] == info['CFBundleShortVersionString']
            assert child['CFBundleVersion'] == info['CFBundleVersion']
        for name in ['LiveContainerShared.framework/LiveContainerShared', 'LiveContainerSwiftUI.framework/LiveContainerSwiftUI', 'TweakLoader.dylib', 'ZSign.dylib']:
            assert 'Payload/zLoader.app/Frameworks/' + name in archive.namelist()
        assert 'Payload/zLoader.app/LiveContainerResources.bundle/de.lproj/Localizable.strings' in archive.namelist()
        assert 'Payload/zLoader.app/LiveContainer-License.md' in archive.namelist()
        credits = json.loads(archive.read('Payload/zLoader.app/OpenSourceCredits.json'))
        components = credits['entries']
        resolved = json.loads((root / 'zLoader.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved').read_text())
        assert {pin['identity'].lower() for pin in resolved['pins']} <= {item['name'].lower() for item in components}
        assert info['CFBundleIcons']['CFBundlePrimaryIcon']['CFBundleIconName'] == 'zLoaderIcon'
        for key in ['CFBundleIcons', 'CFBundleIcons~ipad']:
            alternates = info[key]['CFBundleAlternateIcons']
            assert set(alternates) == {'BlueIcon', 'SnowIcon', 'DarkIcon'}
            for name, item in alternates.items():
                assert item['CFBundleIconName'] == name
        assert {'LiveContainer', 'SideSign', 'litehook', 'ZSign / Feather', 'Substrate compatibility headers'} <= {item['name'] for item in components}
        assert all(item['notices'] and all(notice['text'].strip() for notice in item['notices']) for item in components)
        assert not any('zLoaderTunnelPayload' in name for name in archive.namelist())
        assert not any(name.endswith('embedded.mobileprovision') for name in archive.namelist())
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run(['ditto', '-x', '-k', str(ipa), folder], check=True)
        host = Path(folder) / 'Payload/zLoader.app'
        assets = json.loads(subprocess.check_output(['assetutil', '--info', str(host / 'Assets.car')]))
        layered = {item.get('Name') for item in assets if item.get('AssetType') == 'IconImageStack'}
        assert {'zLoaderIcon', 'BlueIcon', 'SnowIcon', 'DarkIcon'} <= layered
        declared = plistlib.loads(subprocess.check_output(['codesign', '-d', '--entitlements', '-', '--xml', str(host)], stderr=subprocess.DEVNULL))
        assert ('com.apple.developer.networking.networkextension' in declared) == internal
        assert declared['com.apple.security.application-groups'] == ['group.com.zynthec.zLoader']
        groups = declared['keychain-access-groups']
        assert len(groups) == 129
        assert '0000000000.com.zynthec.zLoader.container-signing' in groups
        subprocess.run(['codesign', '--verify', '--deep', '--strict', str(host)], check=True, capture_output=True)
print('PASS external-only IPA: no tunnel provider, recovery payload or host Network Extension entitlement; widget and App Group signatures intact')
