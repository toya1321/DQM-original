"""Render Kirieda's cues and optionally export its original synthesized score."""
import argparse
from pathlib import Path
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
BEAT = 60 / 126
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
RANDOM = np.random.default_rng(329)
TAU = 2 * np.pi

# Chord tones and melodies are MIDI pitch numbers. Leads list (beat, pitch, duration).
CHORDS = [
    (40, (52, 55, 59)), (36, (52, 55, 60)), (43, (50, 55, 59)), (35, (51, 54, 57)),
    (40, (52, 55, 59)), (45, (52, 57, 60)), (36, (52, 55, 60)), (35, (51, 54, 59)),
    (40, (52, 55, 59)), (38, (54, 57, 62)), (43, (50, 55, 59)), (47, (51, 54, 57)),
    (45, (52, 57, 60)), (42, (54, 57, 60)), (35, (51, 54, 59)), (40, (52, 55, 59)),
    (36, (52, 55, 60)), (43, (50, 55, 59)), (45, (52, 57, 60)), (40, (52, 55, 59)),
    (36, (52, 55, 60)), (38, (54, 57, 62)), (42, (54, 57, 60)), (35, (51, 54, 59)),
    (40, (52, 55, 59)), (38, (54, 57, 62)), (36, (52, 55, 60)), (35, (51, 54, 57)),
    (45, (52, 57, 60)), (40, (52, 55, 59)), (42, (54, 57, 60)), (35, (51, 54, 57)),
]
LEAD = [
    [(0, 64, .78), (1, 67, .40), (1.5, 69, .42), (2, 71, 1.17), (3.5, 67, .46)],
    [(0, 72, .85), (1, 76, .67), (2, 74, .40), (2.5, 72, .44), (3, 67, .88)],
    [(0, 71, .56), (.75, 69, .22), (1, 67, 1.32), (2.5, 74, .40), (3, 71, .82)],
    [(0, 69, .66), (1, 66, .38), (1.5, 63, .43), (2, 66, .90), (3.25, 71, .58)],
    [(0, 76, 1.44), (1.5, 74, .37), (2, 71, .65), (3, 67, .85)],
    [(0, 69, .60), (.75, 72, .23), (1, 76, .51), (2, 81, .99), (3.25, 76, .60)],
    [(0, 79, .75), (1, 76, .75), (2, 72, .44), (2.5, 74, .44), (3, 76, .76)],
    [(0, 75, .66), (1, 71, 1.45), (2.5, 69, .5), (3.25, 66, .53)],
    [(0, 64, .58), (.75, 67, .22), (1, 71, .85), (2, 76, .67), (3, 74, .89)],
    [(0, 69, .67), (1, 74, .38), (1.5, 76, .38), (2, 78, .77), (3, 74, .65)],
    [(0, 79, .75), (1, 74, .55), (2, 71, .70), (3, 67, .86)],
    [(0, 69, .72), (1, 66, .40), (1.5, 63, .44), (2, 71, 1.51)],
    [(0, 72, .72), (1, 76, 1.38), (2.5, 74, .40), (3, 72, .73)],
    [(0, 78, .73), (1, 76, .39), (1.5, 72, .39), (2, 69, .71), (3, 66, .83)],
    [(0, 71, .65), (1, 75, .42), (1.5, 78, .47), (2, 81, 1.54)],
    [(0, 79, 1.44), (1.5, 76, .42), (2, 71, .80), (3, 64, .66)],
    [(0, 72, 1.85), (2, 76, .65), (3, 79, .72)],
    [(0, 78, .94), (1, 74, 1.33), (2.5, 71, .40), (3, 74, .75)],
    [(0, 76, 1.82), (2, 81, .62), (3, 79, .80)],
    [(0, 76, .82), (1, 71, .78), (2, 67, 1.68)],
    [(0, 72, .66), (1, 67, .42), (1.5, 72, .41), (2, 76, 1.63)],
    [(0, 74, .76), (1, 78, 1.38), (2.5, 76, .42), (3, 74, .69)],
    [(0, 72, .72), (1, 69, .76), (2, 66, .81), (3, 69, .83)],
    [(0, 75, 1.44), (1.5, 78, .38), (2, 81, .72), (3, 75, .76)],
    [(0, 76, .85), (1, 79, .4), (1.5, 81, .40), (2, 83, 1.26), (3.5, 79, .39)],
    [(0, 78, .64), (.75, 74, .2), (1, 69, .79), (2, 74, .73), (3, 78, .78)],
    [(0, 79, 1.40), (1.5, 76, .40), (2, 72, .83), (3, 76, .81)],
    [(0, 75, .67), (1, 78, .39), (1.5, 81, .41), (2, 83, 1.42)],
    [(0, 84, .73), (1, 81, .76), (2, 76, 1.62)],
    [(0, 79, .67), (1, 76, .44), (1.5, 71, .42), (2, 76, 1.53)],
    [(0, 78, .80), (1, 72, .80), (2, 69, .80), (3, 66, .80)],
    [(0, 71, .64), (1, 75, .4), (1.5, 78, .4), (2, 81, .68), (3, 75, .72)],
]


def times(seconds):
    return np.arange(round(RATE * seconds), dtype=np.float64) / RATE


def smooth_noise(t, low=0, high=4000):
    white = RANDOM.standard_normal(t.size)
    frequencies = np.fft.rfftfreq(t.size, 1 / RATE)
    rolloff = 1 / (1 + (frequencies / high) ** 6)
    if low:
        rolloff *= frequencies**4 / (frequencies**4 + low**4)
    return np.fft.irfft(np.fft.rfft(white) * rolloff, t.size)


def contour(t, held, attack, release):
    rise = np.minimum(1, t / attack) ** .76
    fall = np.clip(1 - (t - held) / release, 0, 1) ** 1.7
    return rise * fall


def tone(instrument, note, held):
    attack, release, partials = {
        "horn": (.065, .26, (1, .59, .30, .22, .085, .056, .023)),
        "bow": (.075, .24, (1, .70, .48, .33, .25, .16, .12, .055, .038)),
        "spiccato": (.022, .12, (1, .65, .42, .26, .19, .13, .089, .06)),
        "wind": (.058, .19, (1, .22, .31, .041, .021)),
        "bass": (.030, .21, (1, .63, .32, .14, .057)),
    }[instrument]
    f = 440 * 2 ** ((note - 69) / 12)
    t = times(held + release)
    phase = TAU * f * t
    vibrato = np.sin(TAU * 5.1 * t) * np.minimum(1, t * 2.8)
    spread = .0027 if instrument in ("bow", "spiccato") else .0016
    swell = 1 - np.exp(-t * 6)
    sound = np.zeros_like(t)
    for index, gain in enumerate(partials, 1):
        if index * f >= 13200:
            break
        articulation = .42 + .58 * swell if index >= 3 else 1.0
        sound += gain * articulation * (
            .56 * np.sin(index * (phase + vibrato * .17) + .22 * index)
            + .25 * np.sin(index * (phase * (1 + spread) - vibrato * .25) + .81 * index)
            + .19 * np.sin(index * (phase * (1 - spread * .63) + vibrato * .14) + 1.1 * index)
        )
    envelope = contour(t, held, attack, release)
    if instrument == "spiccato":
        envelope *= .40 + .60 * np.exp(-9 * t)
    if instrument in ("bow", "spiccato", "wind", "horn"):
        breath = .09 if instrument == "spiccato" else .045
        sound += breath * smooth_noise(t, 470, 4250) * (.25 + .75 * np.exp(-10 * t))
    return sound * envelope * (.91 + .09 * swell) / max(1.0, sum(partials) * .59)


def drum(t, f, decay):
    phase = TAU * (f * t + 24 * (1 - np.exp(-17 * t)) / 17)
    body = (.92 * np.sin(phase) + .42 * np.sin(phase * 1.61) + .22 * np.sin(phase * 2.18))
    skin = smooth_noise(t, 160, 2300) * np.exp(-31 * t)
    return (body * np.exp(-decay * t) + .46 * skin) * np.minimum(1, t * 360)


def percussion(kind, f=0):
    if kind == "war_drum":
        return drum(times(.81), f, 5.9)
    if kind == "timpani":
        return drum(times(.57), f, 10.5)
    if kind == "snare":
        t = times(.24)
        return (smooth_noise(t, 360, 4550) + .31 * np.sin(TAU * 188 * t)) * np.exp(-24 * t) * np.minimum(1, t * 410)
    t = times(1.02)
    return smooth_noise(t, 1450, 8900) * np.exp(-4.5 * t) * np.minimum(1, t * 140)


def reflections(dry, taps, wrap=False):
    wet = dry.copy()
    for delay, strength in taps:
        offset = round(delay * RATE)
        if wrap:
            wet += np.roll(dry[:, ::-1], offset, axis=0) * strength
        elif offset < dry.shape[0]:
            wet[offset:] += dry[:-offset, ::-1] * strength
    return wet


def write_wav(path, samples, peak):
    normalized = samples * (peak / max(.000001, np.max(np.abs(samples))))
    pcm = np.round(normalized * 32767).astype("<i2")
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1 if pcm.ndim == 1 else pcm.shape[1])
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(pcm.tobytes())


def score():
    mix = np.zeros((round(RATE * 4 * BEAT * len(CHORDS)), 2), dtype=np.float32)

    def add(sample, at, strength, pan):
        index = (np.arange(sample.size) + round(at * BEAT * RATE)) % mix.shape[0]
        width = np.sqrt(np.array([(1 - pan) / 2, (1 + pan) / 2]))
        mix[index] += sample[:, None] * width * strength

    def note(instrument, pitch, at, held, strength, pan):
        add(tone(instrument, pitch, held * BEAT), at, strength, pan)

    for bar, (bass, chord) in enumerate(CHORDS):
        base = bar * 4
        quiet = 16 <= bar < 22
        climax = bar >= 24
        for position, pitch, held, weight in ((0, bass, .87, 1), (1.5, bass + 12, .34, .66),
                                              (2, bass, .71, .88), (3.25, bass + 7, .49, .67)):
            note("bass", pitch, base + position, held, weight * (.18 if quiet else .25), -.12)
        for step, (degree, weight) in enumerate(((0, 1), (2, .57), (1, .80), (0, .50), (2, .92), (1, .57), (2, .74), (0, .47))):
            launch = base + step * .5
            if quiet and step % 2:
                continue
            note("spiccato", chord[degree], launch, .32, weight * (.092 if quiet else .168), -.44)
            if not quiet:
                octave = 12 if step % 4 in (1, 3) else 0
                note("spiccato", chord[degree] + octave, launch + .031, .25, weight * .091, .38)
        for index, pitch in enumerate(chord):
            note("bow", pitch + (0 if index == 0 else 12), base + index * .056, 3.51,
                 (.115 if quiet else .088) * (1 if index == 0 else .74), (-.39, .26, .52)[index])
        for index, (position, pitch, held) in enumerate(LEAD[bar]):
            louder = 1 if index == 0 else .82
            note("bow" if quiet else "horn", pitch - 12, base + position, held,
                 louder * (.205 if quiet else .302), .03)
            if not quiet and (held >= .75 or climax):
                note("bow", pitch - 12, base + position + .017, held * .93, .114, -.30)
                note("wind", pitch, base + position + .038, held * .81, .13, .34)
            if climax and held >= .7:
                note("horn", pitch - 24, base + position + .052, held * .9, .105, .29)
        if bar % 4 in (1, 3) and not quiet:
            for position, degree in ((2.75, 1), (3.25, 2), (3.75, 0)):
                note("wind", chord[degree] + 12, base + position, .31, .088, .48)
        for position, strength in ((0, .36), (1.5, .15), (2.5, .24)):
            add(percussion("war_drum", 63 + (bar % 4) * 2), base + position, strength * (.56 if quiet else 1), -.07)
        if not quiet:
            timpani_pitch = 440 * 2 ** ((bass - 69) / 12)
            for position, strength in ((1, .14), (2.75, .079), (3.5, .14)):
                add(percussion("timpani", timpani_pitch * 1.34), base + position, strength, .27)
            for position, strength in ((1, .14), (3, .15)):
                add(percussion("snare"), base + position, strength, -.25)
        if bar in (0, 8, 15, 23, 24, 28, 31):
            add(percussion("cymbal"), base, .14, .44)

    # Carry the room energy through the end of the loop without a hard reset.
    wet = reflections(mix, ((.037, .18), (.071, .13), (.109, .092), (.162, .061),
                            (.223, .048), (.304, .038), (.387, .027)), wrap=True)
    return np.tanh(wet * 1.32)


EFFECTS = {
    # File name: (duration in seconds, maximum sample amplitude)
    "swing": (.26, .62), "strike": (.49, .86), "heavy": (.74, .87),
    "flame": (.57, .76), "burst": (.81, .86),
    "heal": (.88, .68), "select": (.12, .43), "alert": (.46, .60),
    "encounter": (.85, .79), "join": (1.33, .75), "scout_charge": (.99, .73),
    "scout_hit": (.61, .85), "scout_wait": (.93, .60), "scout_refuse": (.69, .64),
    "scout_tick": (.064, .56),
}


def swept_phase(t, start, end, speed):
    return TAU * (end * t + (start - end) * (1 - np.exp(-speed * t)) / speed)


def bell(t, pitch, damp):
    phase = TAU * (440 * 2 ** ((pitch - 69) / 12)) * t
    return (np.sin(phase) + .24 * np.sin(phase * 2.012) * np.exp(-t * 4)
            + .10 * np.sin(phase * 3.93) * np.exp(-t * 8)) * np.exp(-t * damp) * np.minimum(1, t * 190)


def effect(name):
    duration, _ = EFFECTS[name]
    t = times(duration)
    if name == "scout_tick":
        phase = swept_phase(t, 985, 1135, 36)
        envelope = np.minimum(1, t / .005) * np.clip((duration - t) / .022, 0, 1) ** 2
        return (np.sin(phase) + .27 * np.sin(2 * phase)) * envelope
    mix = np.zeros((t.size, 2))

    def layer(sample, delay=0.0, strength=1.0, pan=0.0):
        offset = round(delay * RATE)
        count = min(sample.size, t.size - offset)
        stereo = np.sqrt([(1 - pan) / 2, (1 + pan) / 2])
        mix[offset:offset + count] += sample[:count, None] * stereo * strength

    if name in ("strike", "heavy", "burst", "scout_hit"):
        fundamental = {"strike": 103, "heavy": 73, "burst": 68, "scout_hit": 87}[name]
        body = drum(t, fundamental, 10 if name == "strike" else 6.9)
        crack = smooth_noise(t, 480, 4850) * np.exp(-t * 34)
        skin_resonance = np.sin(swept_phase(t, 346, 209 + fundamental * .18, 19)) * np.exp(-t * 13)
        layer(body, strength=.98)
        layer(crack, strength=.99, pan=.14)
        layer(skin_resonance * np.minimum(1, t * 310), strength=.43, pan=-.15)
        layer(drum(t, fundamental * .85, 10.2), .056, .31, -.23)
        if name == "burst":
            layer(smooth_noise(t, 180, 1950) * np.exp(-t * 9.5), .007, .92, -.37)
        if name == "scout_hit":
            layer(bell(t, 72, 9.2), .025, .34, .33)
            layer(bell(t, 55, 8.4), .016, .32, -.24)
    elif name == "swing":
        shape = np.sin(np.pi * t / duration) ** 2.8
        rush = smooth_noise(t, 290, 4320) * shape
        edge = np.sin(swept_phase(t, 570, 96, 11)) * shape
        layer(rush, strength=1.0, pan=-.31)
        layer(rush, .021, .69, .38)
        layer(edge, .011, .33, .1)
    elif name in ("scout_charge", "encounter"):
        shape = np.sin(np.pi * t / duration) ** 1.28
        phase = swept_phase(t, 68, 251 if name == "encounter" else 174, 2.3)
        rumble = (np.sin(phase) + .43 * np.sin(phase * 1.99) + .20 * np.sin(phase * 3.04)) * shape
        air = smooth_noise(t, 380, 4220) * shape * (.76 + .24 * np.sin(TAU * 31 * t))
        layer(rumble, strength=.76)
        layer(air, strength=.86, pan=-.31)
        if name == "encounter":
            layer(drum(t, 77, 8.2), .23, 1.03)
        elif name == "scout_charge":
            layer(bell(t, 53, 5.0), .17, .42, -.32)
            layer(bell(t, 60, 4.9), .32, .33, .30)
    elif name == "flame":
        pulse = np.minimum(1, t * 45) * np.exp(-t * 6.2)
        rush = smooth_noise(t, 195, 3360) * (.78 + .22 * np.sin(TAU * 33 * t))
        layer((rush + .50 * np.sin(swept_phase(t, 152, 57, 11.5))) * pulse, strength=.91, pan=-.30)
        layer(smooth_noise(t, 1330, 6330) * np.exp(-t * 11), .039, .34, .39)
    elif name in ("scout_wait", "scout_refuse"):
        layer(drum(t, 68 if name == "scout_wait" else 77, 9.8), .008, .61)
        if name == "scout_wait":
            layer(drum(t, 74, 11), .33, .59)
            layer(tone("bow", 50, .59), .12, .29, -.22)
        else:
            phase = swept_phase(t, 225, 84, 6.2)
            layer((np.sin(phase) + .26 * np.sin(phase * 2.23)) * np.exp(-6 * t), .041, .67)
    elif name == "select":
        layer(drum(t, 224, 54), strength=.57)
        layer(bell(t, 72, 39), .011, .36)
    else:
        notes = {
            "alert": ((0, 57), (.14, 63)),
            "heal": ((0, 55), (.068, 62), (.146, 67), (.255, 71)),
            "join": ((0, 55), (.13, 59), (.25, 62), (.4, 67)),
        }[name]
        for index, (start, pitch) in enumerate(notes):
            pan = .29 if index % 2 else -.26
            layer(bell(t, pitch, 6.0 if name == "join" else 8.0), start, .71, pan)
        if name == "join":
            for pitch, pan in ((43, -.24), (55, 0.0), (59, .17), (62, .29)):
                layer(tone("horn", pitch, .49), .36, .28, pan)
            layer(drum(t, 84, 8.0), .38, .27)

    wet = reflections(mix, ((.031, .21), (.059, .111), (.097, .081), (.153, .041)))
    lead, tail = round(RATE * .002), round(RATE * .045)
    wet[:lead] *= np.linspace(0, 1, lead)[:, None]
    wet[-tail:] *= np.linspace(1, 0, tail)[:, None]
    return np.tanh(wet * 1.12)


def render_original_score(destination):
    with tempfile.TemporaryDirectory() as staging:
        unmixed = Path(staging) / "battle.wav"
        write_wav(unmixed, score(), .83)
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(unmixed),
                        "-codec:a", "libvorbis", "-q:a", "5", str(destination)], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--original-score", type=Path, help="Write the synthesized score to a separate Ogg file.")
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, (_, peak) in EFFECTS.items():
        write_wav(OUTPUT / f"{name}.wav", effect(name), peak)
    if args.original_score is not None:
        render_original_score(args.original_score)


if __name__ == "__main__":
    main()
