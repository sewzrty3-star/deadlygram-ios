#!/usr/bin/env python3
"""Rewrite the fake provisioning profiles for the DeadlyGram bundle id.

The bundled profiles were exported from an App Store build and therefore carry
the original application-identifier. Bazel refuses to build a target whose
bundle id differs from the one in its provisioning profile, so every profile is
re-issued with our own application-identifier and app groups, then re-signed.
The signature only has to decode: verification is always done with -noverify.
"""

import os
import re
import subprocess
import sys

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
PROFILES_DIR = os.path.join(BASE_DIR, 'profiles')
CERT_PATH = os.path.join(BASE_DIR, 'profile-signer.cert.pem')
KEY_PATH = os.path.join(BASE_DIR, 'profile-signer.key.pem')

OLD_BUNDLE_ID = 'ph.telegra.Telegraph'
NEW_BUNDLE_ID = 'com.deadlygram.app'

# The bundled profiles expired; Bazel refuses to build with an expired profile.
EXPIRATION_RE = re.compile(
    r'(<key>ExpirationDate</key>\s*<date>)[^<]*(</date>)'
)
NEW_EXPIRATION = '2045-01-01T00:00:00Z'

if sys.platform == 'win32':
    OPENSSL = 'C:\\Program Files\\Git\\usr\\bin\\openssl.exe'
else:
    OPENSSL = 'openssl'


def run(arguments, input_data=None):
    result = subprocess.run(
        [OPENSSL] + arguments,
        input=input_data,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    if result.returncode != 0:
        sys.stderr.write(result.stderr.decode('utf-8', 'replace'))
        raise RuntimeError('openssl failed: ' + ' '.join(arguments))
    return result.stdout


def ensure_signer():
    if os.path.exists(CERT_PATH) and os.path.exists(KEY_PATH):
        return
    run([
        'req', '-x509', '-newkey', 'rsa:2048',
        '-keyout', KEY_PATH,
        '-out', CERT_PATH,
        '-days', '7300',
        '-nodes',
        '-subj', '/CN=DeadlyGram Provisioning Signer',
    ])


def normalize(text):
    # openssl talks text mode on Windows, so line endings are not preserved.
    return text.replace('\r\n', '\n').replace('\r', '\n')


def main():
    ensure_signer()
    for file_name in sorted(os.listdir(PROFILES_DIR)):
        if not file_name.endswith('.mobileprovision'):
            continue
        file_path = os.path.join(PROFILES_DIR, file_name)

        plist = run([
            'smime', '-inform', 'der', '-verify', '-noverify',
            '-in', file_path,
        ])
        text = normalize(plist.decode('utf-8'))
        if OLD_BUNDLE_ID not in text and NEW_BUNDLE_ID not in text:
            print('{}: no known bundle id, skipped'.format(file_name))
            continue

        text = text.replace(OLD_BUNDLE_ID, NEW_BUNDLE_ID)
        text = EXPIRATION_RE.sub(r'\g<1>' + NEW_EXPIRATION + r'\g<2>', text)
        signed = run([
            'smime', '-sign',
            '-signer', CERT_PATH,
            '-inkey', KEY_PATH,
            '-outform', 'der',
            '-nodetach',
        ], input_data=text.encode('utf-8'))

        with open(file_path, 'wb') as file:
            file.write(signed)

        check = normalize(run([
            'smime', '-inform', 'der', '-verify', '-noverify',
            '-in', file_path,
        ]).decode('utf-8'))
        if check != text:
            raise RuntimeError('{}: roundtrip mismatch'.format(file_name))
        print('{}: rewritten and verified ({} bytes)'.format(file_name, len(signed)))


if __name__ == '__main__':
    main()
