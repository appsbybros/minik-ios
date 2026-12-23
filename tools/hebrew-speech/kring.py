"""The ring in Hila's k (owner 2026-12-20/21: a "metallic echo" on הכול, קודם, כל הכבוד, מקום, כדי).

Right after the silent closure of some of her k's, a narrow band around 9.2 kHz (8.2-10.6 kHz) is 10-16 dB denser
than 4.5-8 kHz for 30-50 ms; a k she says well (the k of הקשיבו) has that band about 6 dB under 4.5-8 kHz. quiet()
finds those rings and turns down only the high band, only inside the k, from the PCM; every other sample of the clip
is returned unchanged. encode() in hebrew_speech.py calls it for every clip.

Versions:
- 'v1' (approved on page 6, 2026-12-21): 7.8-10.8 kHz brought to the 4.5-8 kHz level, frame by frame.
- 'v2' (page 7, approved 2026-12-22; the one in use): the ring followed until it ends, 7.8-12 kHz, each bin clamped
  to 6 dB under 4.5-8 kHz (no peak left). The owner heard "a very very subtle weak noise" after v1.
Needs numpy (the tts-venv has it)."""
import numpy as np

VERSION = 'v2'
R_BAND, N_BAND, V_BAND = (8200, 10600), (4500, 8000), (150, 900)


def _stft(x, win, hop):
    w = np.sqrt(np.hanning(win + 1)[:-1])
    pad = np.concatenate([np.zeros(win), x, np.zeros(win)])
    return np.array([np.fft.rfft(pad[s:s + win] * w) for s in range(0, len(pad) - win, hop)]), w


def _istft(F, w, hop, n):
    win = len(w)
    out = np.zeros((len(F) - 1) * hop + win)
    norm = np.zeros_like(out)
    for i, f in enumerate(F):
        out[i * hop:i * hop + win] += np.fft.irfft(f, win) * w
        norm[i * hop:i * hop + win] += w ** 2
    return (out / np.maximum(norm, 1e-9))[win:win + n]


def rings(x, rate, version=None):
    """[(first frame, end frame)] of each ring, and the analysis. A ring: >= 5 ms where 8.2-10.6 kHz is on average
    >= 9.5 dB denser than 4.5-8 kHz, after a stop closure (the clip 30 dB under its peak within the 40 ms before), in
    the unvoiced part (150-900 Hz at most 25 dB over the ring). Found on 2026-12-21 in exactly the k's the owner named."""
    version = version or VERSION
    win, hop = 256 * rate // 24000, 48 * rate // 24000
    F, w = _stft(x, win, hop)
    f = np.fft.rfftfreq(win, 1 / rate)
    P = np.abs(F) ** 2
    dens = lambda band: P[:, (f >= band[0]) & (f < band[1])].mean(axis=1) + 1e-9
    R, N, V = dens(R_BAND), dens(N_BAND), dens(V_BAND)
    tot = 10 * np.log10(P.sum(axis=1) + 1e-9)
    ms = hop / rate * 1000
    ex = 10 * np.log10(R / N)
    flag = (ex >= 5) & (10 * np.log10(R) > 10 * np.log10(R.max()) - 30)
    found, i = [], 0
    while i < len(flag):
        if flag[i]:
            j = i
            while j < len(flag) and flag[j:j + 3].any():
                j += 1
            closure = tot[max(0, i - int(40 / ms)):i].min() - tot.max() if i else 0
            voiced = 10 * np.log10((V[i:j] / R[i:j]).mean())
            if (j - i) * ms >= 5 and ex[i:j].mean() >= 9.5 and closure <= -30 and voiced <= 25:
                end = j
                if version == 'v2':
                    while end < len(ex) and (end - i) * ms < 120 and (ex[end:end + 3] > 0).any():
                        end += 1
                found.append((max(0, i - 1), min(len(flag), end + 1)))
            i = j
        i += 1
    return found, (F, w, f, R, N, hop, win, ms)


def quiet(samples, rate, version=None):
    """The clip (int16 samples) with every k ring turned down; unchanged (the same object) if it has none."""
    version = version or VERSION
    x = np.frombuffer(bytes(samples), dtype=np.int16).astype(float) if not isinstance(samples, np.ndarray) \
        else samples.astype(float)
    if len(x) < rate // 20:
        return samples
    found, (F, w, f, R, N, hop, win, ms) = rings(x, rate, version)
    if not found:
        return samples
    fade = max(1, int(3 / ms))
    mask_t = np.zeros(len(F))
    for a, b in found:
        mask_t[a:b] = 1
        for k in range(1, fade + 1):
            if a - k >= 0:
                mask_t[a - k] = max(mask_t[a - k], 1 - k / (fade + 1))
            if b + k - 1 < len(F):
                mask_t[b + k - 1] = max(mask_t[b + k - 1], 1 - k / (fade + 1))
    if version == 'v1':
        gain = np.clip(1 / np.sqrt(np.maximum(R / N, 1)), 10 ** (-20 / 20), 1)
        g_t = np.ones(len(F))
        for a, b in found:
            g_ev = np.convolve(gain[a:b], np.ones(3) / 3, 'same')
            g_t[a:b] = g_ev
            g_t[max(0, a - fade):a] = g_ev[0]
            g_t[b:b + fade] = g_ev[-1]
        taper = np.interp(f, [7400, 8000, 10800, 11400], [0, 1, 1, 0])
        Gf = 1 - np.outer(mask_t * (1 - g_t), taper)
    else:
        taper = np.interp(f, [7200, 7800], [0, 1])
        target = np.sqrt(N * 10 ** (-6 / 10))
        g = 1 - taper[None, :] * (1 - np.minimum(1, target[:, None] / (np.abs(F) + 1e-12)))
        for a, b in found:
            g[max(0, a - fade):a] = g[a]
            g[b:b + fade] = g[b - 1]
        Gf = 1 - mask_t[:, None] * (1 - g)
        Gf[:, f < 7200] = 1
    y = _istft(F * Gf, w, hop, len(x))
    m = np.repeat(mask_t > 0, hop)
    m = np.concatenate([m, np.zeros(max(0, len(x) + win - len(m)), bool)])[win - win // 2:win - win // 2 + len(x)]
    keep = np.convolve(m.astype(float), np.ones(win) / win, 'same') > 0
    return np.clip(np.round(np.where(keep, y, x)), -32768, 32767).astype(np.int16)
