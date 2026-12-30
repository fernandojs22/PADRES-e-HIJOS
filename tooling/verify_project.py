#!/usr/bin/env python3
"""Ejecuta verificaciones del proyecto con registros y resultados breves."""

import argparse
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parent.parent
CACHE = Path(tempfile.gettempdir()) / 'cofre-verificaciones'


def commands(mode, simulator, only_testing):
    """Construye las verificaciones sin iniciar procesos."""
    xcode = ['xcodebuild', '-project', 'Alcancia.xcodeproj', '-scheme', 'Alcancia']
    builds = [
        (f'build-{config.lower()}', xcode + [
            '-configuration', config, '-destination', 'generic/platform=iOS Simulator',
            '-derivedDataPath', str(CACHE / 'build'), 'CODE_SIGNING_ALLOWED=NO', 'build',
        ]) for config in ('Debug', 'Release')
    ]
    tests = xcode + [
        '-configuration', 'Debug', '-destination', f'platform=iOS Simulator,id={simulator}',
        '-derivedDataPath', str(CACHE / 'tests'),
    ]
    if only_testing:
        tests.append(f'-only-testing:{only_testing}')
    tests.append('test')  # Conserva la firma para que el anfitrión pueda abrir CloudKit.
    security = ['swift', 'test', '--package-path', 'security/authorization']
    result = []
    if mode in ('build', 'full'):
        result.extend(builds)
    if mode in ('test', 'full'):
        result.append(('xcode-tests', tests))
    if mode in ('security', 'full'):
        result.append(('authorization', security))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=('build', 'test', 'security', 'full'))
    parser.add_argument('--simulator', help='Identificador del simulador para las pruebas Xcode')
    parser.add_argument('--only-testing', help='Prueba concreta de Xcode; solo con test')
    parser.add_argument('--plan', action='store_true', help='Mostrar comandos sin ejecutarlos')
    args = parser.parse_args()
    if args.mode in ('test', 'full') and not args.simulator:
        parser.error('indica --simulator con el identificador de un simulador disponible')
    if args.only_testing and args.mode != 'test':
        parser.error('--only-testing se usa únicamente con test, no con la suite completa')

    steps = commands(args.mode, args.simulator, args.only_testing)
    if args.plan:
        for name, command in steps:
            print(f'{name}: {shlex.join(command)}')
        return 0

    CACHE.mkdir(parents=True, exist_ok=True)
    failed = False
    for name, command in steps:
        log = CACHE / f'{name}.log'
        started = time.monotonic()
        print(f'{name}: ejecutando…', flush=True)
        try:
            with log.open('w', encoding='utf-8') as output:
                result = subprocess.run(command, cwd=ROOT, stdout=output,
                                        stderr=subprocess.STDOUT, check=False)
            ok = result.returncode == 0
        except OSError as error:
            log.write_text(f'{error}\n', encoding='utf-8')
            ok = False
        duration = round(time.monotonic() - started, 1)
        print(f'{name}: {"correcto" if ok else "falló"} ({duration} s). Registro: {log}',
              flush=True)
        if not ok:
            failed = True
            print('Últimas líneas del registro:')
            print('\n'.join(log.read_text(encoding='utf-8', errors='replace').splitlines()[-15:]))
    return int(failed)


if __name__ == '__main__':
    sys.exit(main())
