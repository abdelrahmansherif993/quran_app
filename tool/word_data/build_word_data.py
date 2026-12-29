#!/usr/bin/env python3
"""Builds the offline word data used by the long-press word sheet.

Outputs (under assets/words/):
  meanings.json        word meanings, one list of ids per verse, in mushaf word order
  ayah_meanings.json   the meaning of every verse (al-Mukhtasar)
  audio_index.bin      mushaf word -> pronunciation clip
  audio/NN.bin         the clips (Opus packets), 512 per file:
                       u32 n, u32 offsets[n + 1], then per clip
                       u16 pre-skip, u16 packets, u8 sizes[packets], packets

Sources (all CC BY 4.0, credited in README.md and in the app):
  * Word meanings: Tafsir Center for Quranic Studies database (quran.db, table
    word_content_meaning, sha256 10e61f61...cc27), used verbatim. Copy read from
    center-words.json.gz (github.com/ayman-alashkar/zad-alkhair, data/words-src).
  * Verse meanings: "al-Mukhtasar fi Tafsir al-Quran al-Karim", Tafsir Center
    (tafsir/ar/ar-tafsir-al-mukhtasar/NNN.json from meibassam/Quran-Data-JSON).
  * Pronunciation: QuranHive Word-by-Word Audio Dataset (huggingface.co/datasets/
    quranhive/quran_word_by_word_audio), qh-quran-word-audio-files.zip sha256
    507af2b6...808b3, plus the files in its fixes/ folder.

Text is only re-encoded (Unicode NFKC, e.g. Arabic presentation forms to plain
letters) and slips of punctuation in the word meanings are tidied (see tidy);
one entry that is only a typing slip is left out (BROKEN); audio is re-encoded to 12 kbps mono Opus. Nothing is reworded.

Usage:
  DUMP=/tmp/mushaf_words.json flutter test tool/word_data/dump_mushaf_words_test.dart
  python3 tool/word_data/build_word_data.py --mushaf /tmp/mushaf_words.json \
      --center center-words.json.gz --mukhtasar-dir mukhtasar/ \
      --audio-zip qh-quran-word-audio-files.zip --fixes-dir fixes/ --out assets/words
"""

import argparse
import gzip
import json
import os
import re
import struct
import subprocess
import tempfile
import unicodedata
from concurrent.futures import ProcessPoolExecutor

NUMBER = re.compile(r'^[٠-٩۰-۹0-9۝]+$')
STANDALONE_MARKS = {'۞', '۩'}  # rub el hizb, sajda
# Pause signs only (they do not change how a word sounds on its own).
PAUSE_SIGNS = re.compile('[ۖ-ۛ۞۩]')
CLIPS_PER_FILE = 512

# Verses where the mushaf prints two words as one glyph (or one as two).
# Value: for each mushaf word, the source word numbers (1-based) it covers.
def _span(n, joins):
    """Mushaf word i -> list of source word numbers, given joined pairs."""
    out, src = [], 1
    for i in range(n):
        width = joins.get(i, 1)
        out.append(list(range(src, src + width)))
        src += width
    return out

# Entries that say nothing: "جا" for وَأَنَا (7:68). The app then shows the
# meaning of the whole verse. Source word numbers.
BROKEN = {(7, 68, 4): 'جا'}


def tidy(text):
    """Punctuation only, never a letter: Latin ; and , to Arabic, doubled quote
    marks, and a stray > at the end."""
    text = re.sub(r'\s*([;,])\s*', lambda m: {';': '؛ ', ',': '، '}[m[1]], text)
    text = re.sub(r'(?<=[\u0621-\u0652]{2})""', ' "', text).replace('""', '"')
    return re.sub(r'>$', '.', text).strip()


# Tafsir Center splits these mushaf glyphs in two (index of the glyph: 2 words).
CENTER_JOINS = {(12, 11): {2: 2}, (41, 47): {24: 2}, (41, 51): {5: 2}}
# QuranHive differs in more places.
AUDIO_MAP = {
    (12, 11): {2: 2}, (41, 47): {24: 2}, (41, 51): {5: 2}, (15, 7): {0: 2},
}
AUDIO_SHARED = {  # two mushaf words recorded as one: (first index, second index)
    (2, 181): (2, 3), (8, 6): (3, 4), (13, 37): (7, 8), (37, 130): (2, 3),
}


def nfkc(text):
    return unicodedata.normalize('NFKC', text).strip()


def mushaf_words(entry):
    """Unicode words of a verse, aligned 1:1 with the mushaf glyph words."""
    surah, verse, count, std = entry
    words = [w for w in std if not NUMBER.match(w) and w not in STANDALONE_MARKS]
    joins = CENTER_JOINS.get((surah, verse))
    if joins:
        merged, i = [], 0
        for g in range(count):
            width = joins.get(g, 1)
            merged.append(' '.join(words[i:i + width]))
            i += width
        words = merged
    assert len(words) == count, (surah, verse, len(words), count)
    return words


def build_meanings(mushaf, center_path, mukhtasar_dir, out):
    data = json.load(gzip.open(center_path))
    cols = data['columns']
    s_i, a_i, w_i, m_i = (cols.index(c) for c in ('surah', 'ayah', 'word', 'meaning'))
    by_verse = {}
    for row in data['rows']:
        by_verse.setdefault((row[s_i], row[a_i]), {})[row[w_i]] = tidy(nfkc(row[m_i] or ''))

    for (surah, verse, word), slip in BROKEN.items():
        assert by_verse[(surah, verse)][word] == slip
        by_verse[(surah, verse)][word] = ''

    texts, ids, words_out = [], {}, []
    for surah, verse, count, _ in mushaf:
        rows = by_verse[(surah, verse)]
        if (surah, verse) == (2, 1):  # the center numbers الٓمٓ as word 5
            rows = {1: rows[5]}
        spans = _span(count, CENTER_JOINS.get((surah, verse), {}))
        assert sum(len(s) for s in spans) == len(rows), (surah, verse)
        verse_ids = []
        for span in spans:
            text = '\n'.join(rows[n] for n in span if rows[n])
            if text not in ids:
                ids[text] = len(texts)
                texts.append(text)
            verse_ids.append(ids[text])
        words_out.append(verse_ids)

    counts = []
    for surah, verse, _, _ in mushaf:
        if verse == 1:
            counts.append(0)
        counts[-1] += 1
    with open(os.path.join(out, 'meanings.json'), 'w', encoding='utf-8') as f:
        json.dump({'counts': counts, 'texts': texts, 'words': words_out}, f,
                  ensure_ascii=False, separators=(',', ':'))

    verses = []
    for surah, verse, _, _ in mushaf:
        if verse == 1:
            book = json.load(open(os.path.join(mukhtasar_dir, f'{surah:03d}.json'), encoding='utf-8'))
        text = nfkc(book['ayahs'][str(verse)])
        assert text, (surah, verse)
        verses.append(text)
    with open(os.path.join(out, 'ayah_meanings.json'), 'w', encoding='utf-8') as f:
        json.dump({'counts': counts, 'texts': verses}, f, ensure_ascii=False, separators=(',', ':'))
    print('meanings:', len(texts), 'distinct texts;', len(verses), 'verses')


def audio_sources(surah, verse, count):
    """For each mushaf word: the QuranHive word numbers to play (1-based)."""
    if (surah, verse) in AUDIO_SHARED:
        a, b = AUDIO_SHARED[(surah, verse)]
        out, src = [], 1
        for i in range(count):
            out.append([src])
            if i != a:
                src += 1
        return out
    return _span(count, AUDIO_MAP.get((surah, verse), {}))


def ogg_packets(data):
    i, cur, packets = 0, b'', []
    while i < len(data):
        assert data[i:i + 4] == b'OggS'
        nseg = data[i + 26]
        segs = data[i + 27:i + 27 + nseg]
        j = i + 27 + nseg
        for s in segs:
            cur += data[j:j + s]
            j += s
            if s < 255:
                packets.append(cur)
                cur = b''
        i = j
    return packets


def encode(job):
    """job = (clip id, [mp3 paths]) -> (clip id, encoded clip bytes)."""
    clip, paths = job
    with tempfile.TemporaryDirectory() as tmp:
        out = os.path.join(tmp, 'o.ogg')
        cmd = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y']
        for p in paths:
            cmd += ['-f', 'mp3', '-i', p]  # some ID3 tags confuse the format probe
        if len(paths) > 1:
            cmd += ['-filter_complex', ''.join(f'[{k}:a]' for k in range(len(paths))) +
                    f'concat=n={len(paths)}:v=0:a=1']
        cmd += ['-vn', '-ac', '1', '-ar', '16000', '-c:a', 'libopus', '-b:a', '12k', '-vbr', 'on',
                '-application', 'audio', '-frame_duration', '20', out]
        subprocess.run(cmd, check=True)
        packets = ogg_packets(open(out, 'rb').read())
    head, audio = packets[0], packets[2:]
    assert head[:8] == b'OpusHead' and head[9] == 1
    pre_skip = struct.unpack('<H', head[10:12])[0]
    assert all(0 < len(p) < 256 for p in audio), clip
    body = struct.pack('<HH', pre_skip, len(audio)) + bytes(len(p) for p in audio) + b''.join(audio)
    return clip, body


def build_audio(mushaf, zip_path, fixes_dir, out, workers):
    import zipfile
    zf = zipfile.ZipFile(zip_path)
    members = {os.path.basename(n): n for n in zf.namelist() if n.endswith('.mp3')}
    fixes = {f for f in os.listdir(fixes_dir) if f.endswith('.mp3')} if fixes_dir else set()

    # One clip per distinct written word: the same spelling sounds the same on its own.
    key_to_clip, clip_files, word_clips = {}, [], []
    words_per_verse = []
    pending = []  # (verse index, word index, key) waiting for a recording
    for v_i, entry in enumerate(mushaf):
        surah, verse, count, _ = entry
        words = mushaf_words(entry)
        sources = audio_sources(surah, verse, count)
        words_per_verse.append(count)
        shared = AUDIO_SHARED.get((surah, verse))
        for w_i, word in enumerate(words):
            if shared and w_i in shared:  # e.g. بَعۡدَ مَا, recorded as بَعْدَمَا
                word = ' '.join(words[shared[0]:shared[1] + 1])
            key = PAUSE_SIGNS.sub('', word)
            if key not in key_to_clip:
                names = [f'{surah:03d}_{verse:03d}_{n:03d}.mp3' for n in sources[w_i]]
                if all(n in members or n in fixes for n in names):
                    key_to_clip[key] = len(clip_files)
                    clip_files.append(names)
                else:
                    pending.append((len(word_clips), key))
            word_clips.append(key_to_clip.get(key, 0xFFFF))
    for pos, key in pending:  # e.g. al-Fatiha 1:1 has no recording of its own
        word_clips[pos] = key_to_clip.get(key, 0xFFFF)
    missing = sum(1 for c in word_clips if c == 0xFFFF)
    print('audio:', len(clip_files), 'clips for', len(word_clips), 'words;', missing, 'without audio')

    os.makedirs(os.path.join(out, 'audio'), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        jobs = []
        for clip, names in enumerate(clip_files):
            paths = []
            for n in names:
                p = os.path.join(tmp, n)
                if not os.path.exists(p):
                    if n in fixes:
                        with open(os.path.join(fixes_dir, n), 'rb') as src, open(p, 'wb') as dst:
                            dst.write(src.read())
                    else:
                        with open(p, 'wb') as dst:
                            dst.write(zf.read(members[n]))
                paths.append(p)
            jobs.append((clip, paths))
        bodies = [None] * len(clip_files)
        with ProcessPoolExecutor(max_workers=workers) as pool:
            for clip, body in pool.map(encode, jobs, chunksize=64):
                bodies[clip] = body

    for f_i in range(0, len(bodies), CLIPS_PER_FILE):
        chunk = bodies[f_i:f_i + CLIPS_PER_FILE]
        offsets, pos = [], 0
        for body in chunk:
            offsets.append(pos)
            pos += len(body)
        offsets.append(pos)
        with open(os.path.join(out, 'audio', f'{f_i // CLIPS_PER_FILE:02d}.bin'), 'wb') as f:
            f.write(struct.pack('<I', len(chunk)))
            f.write(struct.pack(f'<{len(offsets)}I', *offsets))
            for body in chunk:
                f.write(body)

    with open(os.path.join(out, 'audio_index.bin'), 'wb') as f:
        f.write(b'QWA1')
        f.write(struct.pack('<4I', len(words_per_verse), len(word_clips), len(clip_files), CLIPS_PER_FILE))
        f.write(struct.pack(f'<{len(words_per_verse)}H', *words_per_verse))
        f.write(struct.pack(f'<{len(word_clips)}H', *word_clips))
    total = sum(len(b) for b in bodies)
    print(f'audio: {total / 1e6:.1f} MB in {(len(bodies) + CLIPS_PER_FILE - 1) // CLIPS_PER_FILE} files')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--mushaf', required=True)
    ap.add_argument('--center', required=True)
    ap.add_argument('--mukhtasar-dir', required=True)
    ap.add_argument('--audio-zip')
    ap.add_argument('--fixes-dir')
    ap.add_argument('--out', required=True)
    ap.add_argument('--workers', type=int, default=os.cpu_count())
    args = ap.parse_args()
    mushaf = json.load(open(args.mushaf, encoding='utf-8'))
    for entry in mushaf:
        mushaf_words(entry)  # checks the alignment of every verse
    os.makedirs(args.out, exist_ok=True)
    build_meanings(mushaf, args.center, args.mukhtasar_dir, args.out)
    if args.audio_zip:
        build_audio(mushaf, args.audio_zip, args.fixes_dir, args.out, args.workers)


if __name__ == '__main__':
    main()
