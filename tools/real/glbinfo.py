# Mittlere Eckfarbe (gebackenes Licht) je Material eines Zonen-GLB
import json,struct,sys,numpy as np
b=open("assets/real/zones/%s.glb"%sys.argv[1],"rb").read(); n=struct.unpack("<I",b[12:16])[0]; g=json.loads(b[20:20+n]); bn=b[28+n:]
def acc(i):
    a=g["accessors"][i]; v=g["bufferViews"][a["bufferView"]]; dt={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}[a["componentType"]]; k={"VEC2":2,"VEC3":3,"VEC4":4,"SCALAR":1}[a["type"]]
    return np.frombuffer(bn,dt,a["count"]*k,v.get("byteOffset",0)+a.get("byteOffset",0)).reshape(-1,k)
for m in g["meshes"]:
    for p in m["primitives"]:
        nm=g["materials"][p["material"]]["name"]; c=[k for k in p["attributes"] if k.startswith("COLOR")]; x=acc(p["attributes"][c[0]]).astype(float) if c else np.zeros((1,3)); d=g["accessors"][p["attributes"][c[0]]]["componentType"] if c else 0; x=x/(65535 if d==5123 else 255 if d==5121 else 1); P=g["accessors"][p["attributes"]["POSITION"]]["count"]
        print("%-10s %-44s %6d Ecken %6d Dreiecke"%(m["name"],nm,P,g["accessors"][p["indices"]]["count"]//3),x[:,:3].mean(0).round(3),x[:,:3].max(0).round(2),c)
if len(sys.argv)>2:
    from PIL import Image
    im=np.asarray(Image.open("assets/real/zones/lm_%s.png"%sys.argv[1]).convert("RGB"))/255.; H,W=im.shape[:2]
    for m in g["meshes"]:
        if m["name"]!=sys.argv[1]: continue
        for p in m["primitives"]:
            nm=g["materials"][p["material"]]["name"]; ix=acc(p["indices"]).ravel().reshape(-1,3); U=acc(p["attributes"]["TEXCOORD_1"]); P=acc(p["attributes"]["POSITION"]); c=U[ix].mean(1); v=im[np.clip((c[:,1]*H).astype(int),0,H-1),np.clip((c[:,0]*W).astype(int),0,W-1)]; ar=np.linalg.norm(np.cross(P[ix[:,1]]-P[ix[:,0]],P[ix[:,2]]-P[ix[:,0]]),axis=1)/2; print("%-22s %5d Dreiecke %8.1f m2  Licht %s"%(nm,len(ix),ar.sum(),((v**2*4)*ar[:,None]).sum(0)/ar.sum()))
            if nm.startswith("grass") and len(sys.argv)>3:
                C=P[ix].mean(1)
                for k in np.argsort(C[:,2])[::2]: 
                    if -52<C[k,0]<-44: print("   ",C[k].round(1),ar[k].round(1),v[k].round(2), (U[ix[k]]*W).round(0).tolist())
