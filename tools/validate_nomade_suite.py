"""Run from a checkout with the approved library. No regeneration, downloads or writes to brush files."""
import argparse
import os
from pathlib import Path
import subprocess
import sys
import time
import re

ROOT = Path(__file__).resolve().parents[1]
LOG = ROOT / "docs/01_6_1"
HEADLESS = {
    "godot": "Falhas físicas: 0",
    "refinement": "Falhas: 0",
    "vegetation": "Falhas de vegetacao: 0",
    "atmosphere": "Falhas estruturais de atmosfera: 0",
    "micrograss": "Falhas micrograma: 0",
    "carpet": "Falhas tapete: 0"
}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot",type=Path)
    parser.add_argument("--only",choices=["legacy","import","offline","gallery","runtime","captures","benchmark"])
    parser.add_argument("--benchmark",action="store_true",help="Add the repeated 10 s measurement matrix")
    args=parser.parse_args()
    exe=str(args.godot.resolve(strict=True))
    LOG.mkdir(parents=True,exist_ok=True)
    failures=[]
    def run(name,cmd,expected,timeout=600):
        path=LOG/(name+".log")
        print("Running",name,flush=True)
        start=time.monotonic()
        with path.open("wb") as output:
            try:
                status=subprocess.run(cmd,cwd=ROOT,stdout=output,stderr=subprocess.STDOUT,
                                      timeout=timeout,env=dict(os.environ,PYTHONUTF8="1",PYTHONDONTWRITEBYTECODE="1")).returncode
            except subprocess.TimeoutExpired:
                status=-1
        s=path.read_text(encoding="utf8",errors="replace")
        good=status==0 and expected in s and not re.search(r"ERROR:|Parse Error:|Shader compilation failed|Traceback ",s)
        if not good:failures.append(name)
        print("PASS" if good else "FAIL",name,round(time.monotonic()-start,1),"s",s.strip().splitlines()[-1:] or "empty",flush=True)
    if args.only in (None,"offline"):
        run("unit_final",[sys.executable,"-m","unittest","discover","-s","tests","-p","test_*.py","-v"],"OK")
        run("integrity",[sys.executable,"tests/nomade_integrity.py"],"PASS integrity")
    base=[exe,"--path",str(ROOT)]
    if args.only in (None,"import"):
        run("import_final",base+["--headless","--editor","--import"],"Godot Engine")
    if args.only in (None,"legacy"):
        for test,expected in HEADLESS.items():
            run("legacy_"+test,base+["--headless","--script","res://tests/validate_"+test+".gd","--quit-after","20000"],expected)
    graphics=base+["--rendering-method","forward_plus","--borderless","--resolution","1920x1080","--position","0,0"]
    if args.only in (None,"gallery"):
        run("gallery_final",base+["--rendering-method","forward_plus","--resolution","640x360","--script","res://tests/nomade_gallery.gd","--quit-after","2000"],"GALLERY PASS 59")
    if args.only in (None,"runtime"):
        run("runtime_final",graphics+["--script","res://tests/validate_nomade.gd","--quit-after","20000","--","--official-required","--ambientcg-required"],"Falhas nomade: 0")
    if args.only in (None,"captures"):
        run("captures",graphics+["--script","res://tests/nomade_capture.gd"],"FINISHED captures failed=false",1200)
        if not args.only:
            run("evidence",[sys.executable,"tests/check_nomade_evidence.py"],"PASS 42 matched")
    if args.only=="benchmark" or args.benchmark:
        run("benchmark",graphics+["--script","res://tests/nomade_capture.gd","--","--bench"],"FINISHED benchmark failed=false",1600)
        if "benchmark" not in failures:
            run("benchmark_report",[sys.executable,"tools/report_nomade_benchmark.py"],"33 amostras")
    if failures:raise SystemExit("FAILED: "+", ".join(failures))

if __name__=="__main__":
    main()
