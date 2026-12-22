# Welche Flaechen trifft ein Strahl? ray.py <zone,zone> ox oy oz dx dy dz [laenge]
import json, struct, sys, os, numpy as np
Z = os.path.dirname(os.path.abspath(__file__)) + "/../../assets/real/zones/"; T = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}; N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
o = np.array([float(v) for v in sys.argv[2:5]]); d = np.array([float(v) for v in sys.argv[5:8]]); L = float(sys.argv[8]) if len(sys.argv) > 8 else 5
for z in sys.argv[1].split(","):
    b = open(Z + z + ".glb", "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
    def acc(i): a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; c = N[a["type"]]; return np.frombuffer(B, T[a["componentType"]], a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    for m in j["meshes"]:
        for p in m["primitives"]:
            P = acc(p["attributes"]["POSITION"]).astype(float); I = acc(p["indices"]).reshape(-1, 3); a, e1, e2 = P[I[:, 0]], P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]; h = np.cross(d, e2); det = (e1 * h).sum(1); ok = np.abs(det) > 1e-9; f = np.where(ok, 1 / np.where(ok, det, 1), 0); s = o - a; u = f * (s * h).sum(1); q = np.cross(s, e1); v = f * (q @ d); t = f * (e2 * q).sum(1)
            for i in np.nonzero(ok & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 0) & (t < L))[0]: print("%-8s %-12s %-34s t=%.3f vorn=%s y=%.3f" % (z, m["name"], j["materials"][p["material"]]["name"], t[i], det[i] > 0, (o + d * t[i])[1]))
