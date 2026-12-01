#!/usr/bin/env python3
"""把任意 IPA 克隆成 N 份不同 Bundle ID 的副本。
用法: python3 clone_ipa.py input.ipa out_prefix 2 3
"""
import os, plistlib, shutil, subprocess, sys, tempfile, zipfile

def load(p):
    with open(p, 'rb') as f: return plistlib.load(f)

def save(p, d):
    with open(p, 'wb') as f: plistlib.dump(d, f)

def set_id(bundle, new_id, new_name=None, strip_urls=False):
    ip = os.path.join(bundle, 'Info.plist')
    d = load(ip)
    d['CFBundleIdentifier'] = new_id
    if new_name:
        d['CFBundleDisplayName'] = new_name
        d['CFBundleName'] = new_name
    if strip_urls:
        d.pop('CFBundleURLTypes', None)
    save(ip, d)
    for sub in ('PlugIns', 'Extensions', 'Watch', 'AppClips'):
        base = os.path.join(bundle, sub)
        if not os.path.isdir(base): continue
        for name in sorted(os.listdir(base)):
            p = os.path.join(base, name)
            if not p.endswith(('.appex', '.app')): continue
            sid = load(os.path.join(p, 'Info.plist')).get('CFBundleIdentifier', '')
            set_id(p, new_id + '.' + sid.split('.')[-1])

def main():
    src, prefix = sys.argv[1], sys.argv[2]
    suffixes = sys.argv[3:] or ['2', '3']
    tmp = tempfile.mkdtemp()
    with zipfile.ZipFile(src) as z:
        z.extractall(tmp)
    payload = os.path.join(tmp, 'Payload')
    apps = [n for n in os.listdir(payload) if n.endswith('.app')]
    if not apps: sys.exit('IPA 里没有 Payload/*.app')
    app_src = os.path.join(payload, apps[0])
    info = load(os.path.join(app_src, 'Info.plist'))
    base_id = info['CFBundleIdentifier']
    base_name = info.get('CFBundleDisplayName') or info.get('CFBundleName') or prefix
    os.makedirs('clones', exist_ok=True)
    for s in suffixes:
        work = os.path.join(tmp, 'w' + s)
        os.makedirs(os.path.join(work, 'Payload'), exist_ok=True)
        dst = os.path.join(work, 'Payload', apps[0])
        shutil.copytree(app_src, dst)
        set_id(dst, f'{base_id}.c{s}', f'{base_name} {s}', strip_urls=True)
        out = os.path.abspath(os.path.join('clones', f'{prefix}_{s}.ipa'))
        subprocess.check_call(['zip', '-qry', out, 'Payload'], cwd=work)
        print('wrote', out, os.path.getsize(out))

if __name__ == '__main__':
    main()
