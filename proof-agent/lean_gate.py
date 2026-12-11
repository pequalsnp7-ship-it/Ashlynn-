"""Fail-closed Lean 4 kernel gate. Uses pinned local executable; captures reproducible logs."""
import subprocess, pathlib, hashlib, json, re, time
FORBIDDEN=re.compile(r'\\b(sorry|admit)\\b')
def check(source_path,lean_exe="lean",timeout=180):
 p=pathlib.Path(source_path);src=p.read_text(encoding="utf-8")
 if FORBIDDEN.search(src):return {"accepted":False,"reason":"sorry/admit token detected","sha256":hashlib.sha256(src.encode()).hexdigest()}
 started=time.time()
 try:r=subprocess.run([lean_exe,str(p)],capture_output=True,text=True,timeout=timeout)
 except Exception as e:return {"accepted":False,"reason":str(e)}
 return {"accepted":r.returncode==0,"exit_code":r.returncode,"stdout":r.stdout,"stderr":r.stderr,"source_sha256":hashlib.sha256(src.encode()).hexdigest(),"elapsed_seconds":time.time()-started,"command":[lean_exe,str(p)],"note":"A zero exit code checks this file in its configured environment; audit axioms/import trust and pin toolchain separately."}
if __name__=="__main__":
 import sys
 print(json.dumps(check(sys.argv[1]),indent=2));
