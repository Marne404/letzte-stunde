#!/usr/bin/env python3
"""Baut assets/audio aus den Quellen: freesound (fs:ID), heruntergeladene Pakete (dl/...).
   Alles wird trocken, mono (3D) bzw. stereo (Atmo), auf einheitlichen Pegel gebracht.
   Aufruf: snd.py [name ...]   (ohne Namen: alles)"""
import os, sys, subprocess, time, glob
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fs as freesound

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
SR = 32000
K = "dl/kenney/"
AH = "dl/itch/sfx_ahtu/x/PSX_Horror_SFX_FREE/Clean/OGG/psxhorror_%s_01.ogg"
PA = "dl/itch/sfx_pablo/x/"

def D(src, **kw):
    kw["src"] = src
    return kw

M = {
    # --- Anker ---
    "bell": D("fs:243437", peak=-1),
    "bell_alt": D("fs:378394", peak=-1),
    # --- Schritte (Varianten) ---
    **{"step_concrete_%d" % (i + 1): D(K + "impact-sounds/Audio/footstep_concrete_00%d.ogg" % i, peak=-4) for i in range(5)},
    **{"step_wood_%d" % (i + 1): D(K + "impact-sounds/Audio/footstep_wood_00%d.ogg" % i, peak=-4) for i in range(5)},
    **{"step_carpet_%d" % (i + 1): D(K + "impact-sounds/Audio/footstep_carpet_00%d.ogg" % i, peak=-6) for i in range(5)},
    **{"step_grass_%d" % (i + 1): D(K + "impact-sounds/Audio/footstep_grass_00%d.ogg" % i, peak=-5) for i in range(5)},
    **{"step_gravel_%d" % (i + 1): D(K + "impact-sounds/Audio/footstep_snow_00%d.ogg" % i, peak=-5) for i in range(5)},
    **{"step_lino_%d" % (i + 1): D(K + "rpg-audio/Audio/footstep0%d.ogg" % i, peak=-5, lp=5500) for i in range(5)},
    **{"step_metal_%d" % (i + 1): D(K + "impact-sounds/Audio/impactMetal_light_00%d.ogg" % i, peak=-8, dur=0.25, fo=0.1) for i in range(5)},
    # --- Koerper ---
    "breath_run": D("fs:594409", loop=1.0, rms=-22),
    "breath_sprint": D("fs:456037", start=8, dur=22, loop=1.0, rms=-21),
    "breath_fear": D("fs:213293", loop=0.6, rms=-22, pitch=0.86),
    "breath_strong": D(PA + "**/strong breathe person.wav", rms=-20),
    "gasp_1": D("fs:271245", peak=-3), "gasp_2": D("fs:344407", peak=-3), "gasp_3": D("fs:344415", peak=-3),
    "muffled_1": D("fs:166156", peak=-3, lp=2600), "muffled_2": D("fs:615839", peak=-3, lp=2600),
    "cloth_1": D("fs:556711", peak=-3), "cloth_2": D("fs:320144", peak=-3), "cloth_3": D("fs:493505", peak=-3),
    "cloth_k_1": D(K + "rpg-audio/Audio/cloth1.ogg", peak=-6), "cloth_k_2": D(K + "rpg-audio/Audio/cloth2.ogg", peak=-6),
    "cloth_k_3": D(K + "rpg-audio/Audio/cloth3.ogg", peak=-6),
    "body_fall": D("fs:346695", peak=-2),
    "punch_1": D(K + "impact-sounds/Audio/impactPunch_heavy_000.ogg", peak=-2), "punch_2": D(K + "impact-sounds/Audio/impactPunch_heavy_002.ogg", peak=-2),
    # --- Schluessel / Tueren ---
    "keys_out": D("fs:267711", peak=-4), "keys_jingle": D("fs:390324", peak=-5), "keys_fumble": D("fs:565909", peak=-5),
    "unlock": D("fs:418846", peak=-3), "unlock_long": D("fs:347153", peak=-3),
    "door_slam": D("fs:157258", peak=-1), "door_slam2": D("fs:518738", peak=-1),
    "door_close": D(PA + "**/closing wood door.wav", peak=-3),
    "door_open": D(PA + "**/open door.wav", peak=-4),
    "door_creak": D(AH % "door_wood_creak_open", peak=-4),
    "door_rattle": D("fs:216875", peak=-3),
    "door_heavy": D("fs:473797", peak=-3),
    "door_k_open": D(K + "rpg-audio/Audio/doorOpen_1.ogg", peak=-5), "door_k_close": D(K + "rpg-audio/Audio/doorClose_2.ogg", peak=-4),
    "pound_seq": D("fs:250539", peak=-1),
    "pound_1": D("fs:426618", peak=-1), "pound_2": D("fs:444701", peak=-1, dur=3.2, fo=0.3),
    "pound_monster": D(AH % "door_bang_monster", peak=-1),
    "knock": D(PA + "**/knock door.wav", peak=-3),
    "door_break": D("fs:816456", peak=-0.5), "smash": D("fs:536777", peak=-1),
    "locker_slam": D(AH % "locker_slam", peak=-3),
    "glass_break": D(AH % "glass_break", peak=-2),
    "van_shut": D("fs:138398", peak=-2), "van_open": D("fs:269520", peak=-3),
    "switch": D("fs:440499", peak=-6),
    "zipper": D("fs:531499", peak=-8),
    "paper": D("fs:711853", peak=-6),
    "chair": D("fs:104351", peak=-5, dur=1.6, fo=0.4),
    "chalk": D("fs:378400", rms=-26),
    # --- Atmos (stereo, Loop) ---
    "amb_street": D("fs:148632", start=20, dur=70, loop=4.0, rms=-27, st=True),
    "amb_cityhum": D("fs:385104", start=20, dur=50, loop=4.0, rms=-30, st=True, lp=1800),
    "amb_wind_trees": D("fs:719095", loop=3.0, rms=-27, st=True),
    "amb_class": D("fs:205184", loop=3.0, rms=-32, st=True),
    "amb_hall": D("fs:472677", loop=2.0, rms=-32, st=True),
    "amb_hall_voices": D("fs:455703", start=30, dur=60, loop=4.0, rms=-30, st=True),
    "students_leave": D("fs:450489", rms=-23, st=True, fo=5.0),
    "amb_house": D("fs:656629", loop=4.0, rms=-34, st=True),
    "amb_wind_pa": D(PA + "**/AMBIENCE WIND.wav", loop=2.0, rms=-27, st=True),
    "amb_basement": D(AH % "amb_basement", loop=1.0, rms=-27, st=True),
    "amb_hospital": D(AH % "amb_abandoned_hospital", loop=1.0, rms=-27, st=True),
    "amb_kids": D("fs:274988", start=10, dur=60, loop=4.0, rms=-26, st=True),
    "amb_kids_far": D("fs:84359", loop=2.0, rms=-27, st=True),
    "amb_cicadas": D("fs:398279", start=5, dur=40, loop=3.0, rms=-28, st=True),
    "amb_birds": D("fs:770016", start=10, dur=60, loop=4.0, rms=-27, st=True),
    "amb_space": D("fs:883853", loop=3.0, rms=-27, st=True),
    "amb_underwater": D("fs:572005", loop=1.5, rms=-25, st=True),
    # --- Punktquellen (mono, Loop) ---
    "clock": D("fs:417593", loop=1.0, rms=-27),
    "fluoro": D(AH % "fluorescent_buzz_flicker", loop=0.3, rms=-26),
    "fridge": D("fs:200979", loop=2.0, rms=-28),
    "tv_static": D("fs:335203", loop=0.4, rms=-26),
    "street_lamp": D("fs:750894", loop=2.0, rms=-30),
    "swing": D("fs:60610", loop=1.0, rms=-24),
    "vent": D("fs:838459", loop=2.0, rms=-30),
    "sleep_breath": D(PA + "**/sleeping breathe.wav", loop=0.5, rms=-24),
    "radio_static": D(AH % "radio_static", loop=0.3, rms=-24),
    "whisper": D(AH % "ghost_whisper", rms=-22),
    "car_engine": D("dl/itch/cars_ggbot/x/*/*/Car_Engine_Loop.ogg", loop=0.3, rms=-26),
    # --- Einzelne Welt-Geraeusche ---
    "dog_1": D("fs:813116", peak=-4), "dog_far": D("fs:54545", rms=-24),
    "crow_1": D("fs:813115", peak=-5), "crow_2": D("fs:75162", peak=-5),
    "creak_1": D("fs:502511", peak=-5), "creak_2": D("fs:502505", peak=-5), "creak_3": D("fs:502504", peak=-5), "creak_4": D("fs:506665", peak=-5),
    "creak_k_1": D(K + "rpg-audio/Audio/creak1.ogg", peak=-6), "creak_k_2": D(K + "rpg-audio/Audio/creak2.ogg", peak=-6),
    "car_pass": D("fs:171447", rms=-22),
    "church_bell": D("fs:824588", rms=-24),
    "laugh_child": D("fs:365632", peak=-4), "giggle": D("fs:203230", peak=-5),
    "hull_groan": D("fs:529620", rms=-20),
    "rewind": D("fs:878724", peak=-4),
    "phone_ring": D(AH % "phone_ring_old", peak=-4),
    "heart_real": D(AH % "player_heartbeat", rms=-20),
    "hurt": D(AH % "player_hurt", peak=-3),
    "jumpscare": D(AH % "jumpscare_hit", peak=-1),
    "stinger_boom": D(AH % "stinger_low_boom", peak=-1),
    "riser_psx": D(AH % "riser_tension", peak=-2),
    "musicbox_psx": D(AH % "music_box", rms=-22),
    "impact_scary": D(PA + "**/scary impact.wav", peak=-1),
    "event_1": D(PA + "**/EVENT SOUNDS 1.wav", peak=-3), "event_2": D(PA + "**/EVENT SOUNDS 2.wav", peak=-3),
    "event_3": D(PA + "**/EVENT SOUNDS 3.wav", peak=-3), "event_4": D(PA + "**/EVENT SOUNDS 4.wav", peak=-3),
    "amb_pa_1": D(PA + "**/AMBIENCE 1.wav", loop=2.0, rms=-27, st=True), "amb_pa_2": D(PA + "**/AMBIENCE 2.wav", loop=2.0, rms=-27, st=True),
    "glass_k": D(K + "impact-sounds/Audio/impactGlass_heavy_002.ogg", peak=-4),
    "wood_hit_1": D(K + "impact-sounds/Audio/impactWood_heavy_000.ogg", peak=-2), "wood_hit_2": D(K + "impact-sounds/Audio/impactWood_heavy_003.ogg", peak=-2),
    "plank_1": D(K + "impact-sounds/Audio/impactPlank_medium_001.ogg", peak=-3),
    "latch": D(K + "rpg-audio/Audio/metalLatch.ogg", peak=-5), "click": D(K + "rpg-audio/Audio/metalClick.ogg", peak=-6),
    "book": D(K + "rpg-audio/Audio/bookFlip2.ogg", peak=-6),
}

def resolve(src):
    if src.startswith("fs:"):
        sid = src[3:]
        dest = os.path.join(ROOT, "dl", "fs", sid + ".mp3")
        if not os.path.exists(dest):
            for attempt in range(4):
                try:
                    freesound.get(sid, sid)
                    time.sleep(3.5)
                    break
                except Exception as e:
                    if "429" in str(e):
                        time.sleep(30)
                    else:
                        raise
        return dest
    g = sorted(glob.glob(os.path.join(ROOT, src), recursive=True))
    if not g:
        raise FileNotFoundError(src)
    return g[0]

def decode(path, ch):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", str(ch), "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
    return x.reshape(-1, ch) if ch == 2 else x

def loopify(x, xf):
    n = min(int(xf * SR), len(x) // 3)
    w = np.linspace(0, 1, n)
    if x.ndim == 2: w = w[:, None]
    out = x[:-n].copy()
    out[:n] = x[:n] * w + x[-n:] * (1 - w)
    return out

def build(name):
    from scipy import signal
    d = M[name]
    path = resolve(d["src"])
    ch = 2 if d.get("st") else 1
    x = decode(path, ch)
    if "start" in d: x = x[int(d["start"] * SR):]
    if "dur" in d: x = x[: int(d["dur"] * SR)]
    if "peak" in d and "loop" not in d:
        # Stille vorn/hinten abschneiden
        a = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
        idx = np.where(a > a.max() * 0.012)[0]
        if len(idx):
            x = x[max(0, idx[0] - int(0.004 * SR)): min(len(x), idx[-1] + int(0.08 * SR))]
    if "lp" in d:
        b, a2 = signal.butter(3, d["lp"] / (SR / 2), "low"); x = signal.lfilter(b, a2, x, axis=0)
    if "pitch" in d:
        n = int(len(x) / d["pitch"])
        x = signal.resample(x, n, axis=0)
    b, a2 = signal.butter(2, 35 / (SR / 2), "high"); x = signal.lfilter(b, a2, x, axis=0)
    if "loop" in d:
        x = loopify(x, d["loop"])
    else:
        fi = int(d.get("fi", 0.003) * SR); fo = int(d.get("fo", 0.03) * SR)
        e = np.ones(len(x)); e[:fi] = np.linspace(0, 1, fi); e[-fo:] *= np.linspace(1, 0, fo)
        x = x * (e[:, None] if x.ndim == 2 else e)
    if "rms" in d:
        r = np.sqrt(np.mean(x ** 2)) + 1e-9
        x = x * (10 ** (d["rms"] / 20) / r)
        m = np.abs(x).max()
        if m > 0.97: x = x / m * 0.97
    else:
        x = x / (np.abs(x).max() + 1e-9) * 10 ** (d.get("peak", -3) / 20)
    wav = "/tmp/ls_snd_%s.wav" % name
    from scipy.io import wavfile
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(wav)
    return len(x) / SR

if __name__ == "__main__":
    names = sys.argv[1:] or list(M)
    bad = []
    for n in names:
        if not sys.argv[1:] and os.path.exists(os.path.join(OUT, n + ".ogg")):
            continue
        try:
            dur = build(n)
            print("ok %-18s %.1fs" % (n, dur), flush=True)
        except Exception as e:
            bad.append(n); print("FEHLER", n, str(e)[:120], flush=True)
    print("fertig, fehler:", bad)
