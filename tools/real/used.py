import json, struct, glob, os
R = os.path.dirname(os.path.abspath(__file__)) + "/"; u = set()
for f in glob.glob(R + "../../assets/real/zones/*.glb") + glob.glob(R + "../../assets/real/chars/*.glb"):
    b = open(f, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n])
    for m in j.get("materials", []):
        k = m["name"]; k = k[:-4] if k[-4:-3] == "." and k[-3:].isdigit() else k
        if k.startswith("ph:"): u.add(k)
json.dump(sorted(u), open(R + "used.json", "w"), indent=0); print(len(u), "Modellmaterialien benutzt")
