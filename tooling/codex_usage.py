"""Resume métricas de turnos Codex seleccionados en un registro JSONL local."""

import argparse
from datetime import datetime
import json
from pathlib import Path


TOKEN_FIELDS = ('input_tokens', 'cached_input_tokens', 'output_tokens')


def read_turns(transcript, selected_ids):
    """Lee contadores acumulados y metadatos sin exportar la conversación."""
    turns = {}
    latest = {}
    active = None
    with transcript.open(encoding='utf-8') as stream:
        for line in stream:
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                # El proceso puede estar escribiendo la última línea del registro.
                if line.endswith('\n'):
                    raise
                continue
            payload = event.get('payload', {})
            kind = payload.get('type')
            turn_id = payload.get('turn_id')
            timestamp = event.get('timestamp')
            if event['type'] == 'turn_context' and turn_id in turns:
                turns[turn_id]['model'] = payload.get('model')
                turns[turn_id]['effort'] = payload.get('effort')
            elif kind == 'task_started':
                active = turn_id
                if active in selected_ids:
                    turns[active] = {'start': timestamp, 'baseline': latest}
            elif kind == 'token_count':
                total = (payload.get('info') or {}).get('total_token_usage')
                if total:
                    latest = total
                    if active in turns:
                        turns[active]['last'] = total
            elif kind in ('task_complete', 'turn_aborted') and active == turn_id:
                if active in turns:
                    turns[active]['end'] = timestamp
                active = None
    return turns


def summarize(turns, requested_count):
    totals = {}
    partial = len(turns) != requested_count
    for field in TOKEN_FIELDS:
        deltas = []
        for turn in turns.values():
            before = turn['baseline']
            after = turn.get('last', {})
            if field in before and field in after and after[field] >= before[field]:
                deltas.append(after[field] - before[field])
            else:
                partial = True
        totals[field] = sum(deltas) if deltas else None

    closed = [turn for turn in turns.values() if turn.get('end') and turn.get('start')]
    timing_complete = len(closed) == requested_count
    parse = datetime.fromisoformat
    return {
        'runs': len(turns),
        'models': sorted({
            f"{turn.get('model')} / {turn.get('effort') or 'sin dato'}"
            for turn in turns.values() if turn.get('model')
        }),
        'agent_seconds': sum(
            (parse(turn['end']) - parse(turn['start'])).total_seconds() for turn in closed
        ) if timing_complete else None,
        'elapsed_seconds': (
            parse(max(turn['end'] for turn in closed))
            - parse(min(turn['start'] for turn in closed))
        ).total_seconds() if timing_complete else None,
        **totals,
        'tokens_partial': partial or not timing_complete,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('transcript', type=Path)
    parser.add_argument('turn_id', nargs='+')
    args = parser.parse_args()
    selected = set(args.turn_id)
    try:
        turns = read_turns(args.transcript, selected)
    except (OSError, ValueError) as error:
        parser.exit(1, f'No se pudo leer el registro: {error}\n')
    print(json.dumps(summarize(turns, len(selected)), ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
