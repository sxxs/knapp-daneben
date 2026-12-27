"""Makes the recordings in App/Stimme: every sentence of Bavarian.recordings, spoken by Qwen3-TTS and read back by Whisper.

    <studio>/venvs/mlx/bin/python werkzeug/stimme/sprechen.py <studio> [--neu Teil-des-Namens]

<studio> is a folder with the models (models/), a Python with mlx-audio, soundfile and numpy, and voices to imitate
(out/ref/<voice>.wav, their words in out/ref/chosen.json). Nothing is written there. Needs ffmpeg and swift.
Only missing recordings are made, and those that nobody says any more are deleted.
"""
import argparse, json, os, re, subprocess, sys, tempfile

os.environ.setdefault('HF_HUB_OFFLINE', '1')
import numpy as np
import soundfile as sf

HERE = os.path.dirname(os.path.abspath(__file__))
CLIPS = os.path.normpath(os.path.join(HERE, '../../App/Stimme'))
SEEDS = [42, 7, 101, 5, 2024, 11]
# Whisper writes German, so Bavarian never comes back letter by letter
FINE = 0.15

ONES = 'null eins zwei drei vier fünf sechs sieben acht neun zehn elf zwölf dreizehn vierzehn fünfzehn sechzehn siebzehn achtzehn neunzehn'.split()
TENS = ' . zwanzig dreißig vierzig fünfzig sechzig siebzig achtzig neunzig'.split(' ')[1:]


def number(n):
    if n < 20: return ONES[n]
    if n > 99: return str(n)
    one = n % 10
    return ('' if one == 0 else ('ein' if one == 1 else ONES[one]) + 'und') + TENS[n // 10 - 1]


def letters(text):
    """What is left to compare: Whisper writes 17 or siebzehn as it likes"""
    text = re.sub(r'\d+', lambda m: ' ' + number(int(m.group())) + ' ', text.lower())
    return re.sub(r'[^a-zäöü]', '', re.sub(r'\bcm\b', 'zentimeter', text).replace('ß', 'ss'))


def sounds(text):
    """What Bavarian and the German that Whisper makes of it have in common"""
    text = re.sub(r'\d+', lambda m: ' ' + number(int(m.group())) + ' ', text.lower())
    for said, meant in [(r'\bzwoa?\b', 'zwei'), (r'\b(oa|oans?|oam|oana|a|eins?|eine[mnrs]?)\b', 'ein'), (r'\b(ned|net)\b', 'nicht'), (r'\b(des|dass?)\b', 'das'),
                        (r'\b(da|der|dar)\b', 'der'), (r'\b(is|ist)\b', 'ist'), (r'\b(oi|eu)s\b', 'alles'), (r'\bwos\b', 'was'), (r'\b(i|ich)\b', 'ich'), (r'weida', 'weiter'), (r'\b(augn|aung)\b', 'augen'), (r'\b(sog|sag)', 'sag'), (r'\bkonn', 'kann')]:
        text = re.sub(said, meant, text)
    return letters(text).replace('e', '').translate(str.maketrans('tzpk', 'dsbg'))


def facts(text):
    """Numbers and colours in their order: a dialect may blur everything else"""
    text = re.sub(r'\bzwoa?\b', 'zwei', re.sub(r'\d+', lambda m: ' ' + number(int(m.group())) + ' ', text.lower()))
    return re.findall(r'zwei|drei|vier|fünf|sech|sieb|acht|neun|zehn|zig|rot|gelb|grün|blau|weiß|schwarz|link|recht|vorder|hinter', text)


def distance(a, b):
    row = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        before, row[0] = row[0], i
        for j, y in enumerate(b, 1):
            before, row[j] = row[j], min(row[j] + 1, row[j - 1] + 1, before + (x != y))
    return row[-1]


def tidy(a, sr):
    """Without the silence at both ends, and as loud as all the others. EBU R128 needs longer texts than "Pause." """
    hop = sr // 100
    rms = np.sqrt(np.array([np.mean(a[i:i + hop] ** 2) for i in range(0, len(a) - hop, hop)]) + 1e-12)
    loud = np.where(rms > rms.max() * 10 ** (-45 / 20))[0]
    a = a[max(0, loud[0] * hop - sr * 6 // 100):(loud[-1] + 1) * hop + sr * 12 // 100].copy()
    voiced = rms[rms > rms.max() * 10 ** (-25 / 20)]
    a *= 10 ** (-19 / 20) / np.sqrt(np.mean(voiced ** 2))
    fade = np.linspace(0, 1, sr // 100)
    a[:len(fade)] *= fade
    a[-len(fade):] *= fade[::-1]
    return a


def main():
    args = argparse.ArgumentParser()
    args.add_argument('studio')
    args.add_argument('--stimme', default='rentier')
    args.add_argument('--neu', help='make the recordings with this in their name again')
    args.add_argument('--versuch', type=int, help='take this attempt, whatever Whisper makes of it: somebody has listened to it')
    args = args.parse_args()
    list_ = subprocess.run(['swift', 'run', '--package-path', HERE, 'saetze'], check=True, stdout=subprocess.PIPE).stdout
    lines = {l['name']: l['text'] for l in json.loads(list_)}
    os.makedirs(CLIPS, exist_ok=True)
    for f in os.listdir(CLIPS):
        name = f.removesuffix('.m4a')
        if f.endswith('.m4a') and (name not in lines or args.neu and args.neu in name): os.remove(os.path.join(CLIPS, f))
    todo = {n: t for n, t in lines.items() if not os.path.exists(os.path.join(CLIPS, n + '.m4a'))}
    if not todo: return print('Nichts zu tun')

    import mlx.core as mx
    from mlx_audio.stt.utils import load_model as load_ears
    from mlx_audio.tts.utils import load_model as load_voice
    voice = load_voice(os.path.join(args.studio, 'models/qwen3-tts-1.7b-base-6bit'))
    ears = load_ears(os.path.join(args.studio, 'models/whisper-large-v3-turbo-asr-8bit'))
    refs = os.path.join(args.studio, 'out/ref')
    ref_text = json.load(open(os.path.join(refs, 'chosen.json')))[args.stimme]['ref_text']
    doubtful = []
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, 'take.wav')
        for i, (name, text) in enumerate(reversed(todo.items()), 1):
            best = None
            for seed in SEEDS[args.versuch - 1:args.versuch] if args.versuch else SEEDS:
                mx.random.seed(seed)
                parts, sr = [], voice.sample_rate
                for r in voice.generate(text=text, ref_audio=os.path.join(refs, args.stimme + '.wav'), ref_text=ref_text, lang_code='german', verbose=False):
                    parts.append(np.array(r.audio, dtype=np.float32).reshape(-1))
                mx.clear_cache()
                if not parts or np.abs(np.concatenate(parts)).max() < 0.01: continue
                take = tidy(np.concatenate(parts), sr)
                sf.write(wav, take, sr, subtype='FLOAT')
                heard = ears.generate(wav, language='de', temperature=0.0, condition_on_previous_text=False, verbose=False).text.strip()
                wrong = distance(sounds(text), sounds(heard)) / len(sounds(text)) + (0 if facts(text) == facts(heard) else 0.5)
                # Breath, noise or a second try behind the text is not in what Whisper writes
                if not 7 < len(letters(text)) / (len(take) / sr - 0.18) < 24: wrong += 0.5
                if best is None or wrong < best[0]: best = (wrong, seed, heard, take)
                if wrong <= FINE: break
            wrong, seed, heard, take = best
            sf.write(wav, take, sr, subtype='FLOAT')
            subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', wav, '-af', 'alimiter=limit=0.84:level=false', '-ac', '1', '-ar', '24000',
                            '-map_metadata', '-1', '-c:a', 'aac', '-b:a', '48k', '-movflags', '+faststart', os.path.join(CLIPS, name + '.m4a')], check=True)
            if wrong > FINE: doubtful.append((round(wrong, 2), text, heard))
            print(f'{i}/{len(todo)} {round(len(take) / sr, 1)} s, Versuch {SEEDS.index(seed) + 1}, Abweichung {round(wrong, 2)}: {text}', flush=True)
    print(f'{len(doubtful)} zum Nachhören:')
    for d in sorted(doubtful, reverse=True): print(*d, sep=' | ')


main()
