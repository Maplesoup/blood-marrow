#!/bin/sh
# Three machines, each a process with a folder of its own, whose rooms have names: they are found from everywhere, start again when their machine is killed, outlive another
# release, and where only one may run there is never a second one.   sh apps/marrow/check.sh [FOLDER OF AN EARLIER CHECK]
set -eu; OLD=${1:-}; cd "$(dirname "$0")/../.."; R=$PWD; D=$(mktemp -d /tmp/marrow.XXXXXX); echo "in $D"
P1=""; P2=""; P3=""; trap 'kill -9 $P1 $P2 $P3 2>/dev/null || true' EXIT
if [ -n "$OLD" ]; then cp -r "$OLD/graft" "$OLD/marrow" "$OLD/releases" "$OLD/graft.pub" "$OLD/.graft" "$D/"; cd "$D"; else
  blood build graftctl.main --release --export-rt -o "$D/graft" > "$D/log" 2>&1 || { cat "$D/log"; exit 1; }
  blood build marrowapp.main --release -o "$D/marrow" > "$D/log" 2>&1 || { cat "$D/log"; exit 1; }
  cd "$D"; mkdir -p src/pkg src/apps; cp -r "$R/std" src/; for p in marrow cells graft verify; do cp -r "$R/pkg/$p" src/pkg/; done; cp -r "$R/apps/marrow" "$R/apps/poke" src/apps/
  cd src; echo 'Workspace { members: ["std", "pkg/*", "apps/*"] }' > workspace.blood; "$D/graft" key > ../said; "$D/graft" group > ../said; "$D/graft" build apps/marrow > ../said 2>&1 || { cat ../said; exit 1; }
  # Another release, in which whoever says something says it a hundred times.
  sed -i 's/s.said += 1/s.said += 100/' apps/marrow/main.blood; "$D/graft" build apps/marrow > ../said 2>&1 || { cat ../said; exit 1; }
  cp -r releases graft.pub .graft ../; cd ..; fi
A="$D/graft"; B=${BASE:-7810}; L1="$D/releases/marrowapp-1.so"
bad() { echo "FAILED: $1"; for i in 1 2 3; do q $i list || true; done; tail -n 4 n*/run.log; exit 1; }
q() { n=$1; shift; (cd "$D/n$n" && timeout 30 "$D/marrow" "$@"); }
up() { (cd "$D/n$1"; exec "$A" run >> run.log 2>&1) & eval "P$1=$!"; }
first() { i=$1; shift; (cd "$D/n$i"; exec "$A" run "$L1" --at 127.0.0.1 --port $((B+10*i)) "$@" > run.log 2>&1) & eval "P$i=$!"; sleep 1.5; }
begin() { rm -rf n1 n2 n3; for i in 1 2 3; do mkdir -p n$i/.graft; cp graft.pub n$i/; cp .graft/group n$i/.graft/; echo "$1" > n$i/most_of; done; first 1; first 2 --join 127.0.0.1:$((B+10)); first 3 --join 127.0.0.1:$((B+10)); }
# All of these see so many names, and the same.
same() { N=$1; shift; t=0; while :; do ok=1; L=""; for m in "$@"; do X=$(q $m list 2>/dev/null || true); [ "$(echo "$X" | grep -c .)" = "$N" ] || ok=0; [ -z "$L" ] || [ "$L" = "$X" ] || ok=0; L=$X; done; [ $ok = 1 ] && break; sleep 0.2; t=$((t+1)); [ $t -lt 150 ] || bad "$* should see the same $N names"; done; }
on() { q $1 list | grep -c " $2\$" || true; }
# Nothing is on that machine any more, as another one sees it.
left() { t=0; while [ "$(on $2 $1)" != 0 ]; do sleep 0.2; t=$((t+1)); [ $t -lt 100 ] || bad "others should have taken over from $1"; done; }
# How long each name was without an actor, and with two: from what they wrote down.
cat > when.py <<'X'
import glob,sys
w={}
for f in glob.glob('n?/diary.*'):
    for l in open(f):
        p=l.split()
        if len(p)==3: w.setdefault(p[2],[]).append((int(p[0]),int(p[1])))
gap=over=0
for name,v in w.items():
    v.sort(); gap=max([gap]+[b[0]-a[0] for a,b in zip(v,v[1:])])
    # Whoever wrote goes on after somebody else did: both were there.
    for i in range(len(v)):
        j=i+1
        while j<len(v) and v[j][1]==v[i][1]: j+=1
        k=j
        while k<len(v) and v[k][1]!=v[i][1]: k+=1
        if j<len(v) and k<len(v): over=max(over,min(v[k][0]-v[j][0],v[k][0]-v[j][0]))
print(f"   {len(w)} names, the longest time without an actor {gap} ms")
assert gap<int(sys.argv[1]),gap
if len(sys.argv)>2: assert gap>int(sys.argv[2]),'others did not wait'
X
echo "twenty names, wanted on all three at the same moment"; begin 0
for i in 1 2 3; do (for k in $(seq 20); do q $i say r$k > /dev/null || echo "$i $k" >> missed; done) & eval "W$i=$!"; done; wait $W1 $W2 $W3; [ ! -e missed ] || bad "some had no answer"
same 20 1 2 3; for i in 1 2 3; do [ "$(on 1 $i)" -gt 0 ] || bad "machine $i should have some"; done; for k in 1 7 20; do [ "$(q 2 say r$k | cut -d' ' -f2)" = 4 ] || bad "r$k should have heard four"; done
q 1 leave r20; same 19 1 2 3; q 1 bench; 
echo "a machine is killed, comes back, and the next one is"
for i in 2 3 1; do eval "kill -9 \$P$i"; o=$(( i % 3 + 1 )); left $i $o; same 1019 $o $(( o % 3 + 1 )); up $i; same 1019 1 2 3; done; [ "$(q 1 say r1 | cut -d' ' -f2)" -ge 1 ] || bad "r1 should be there"; python3 -I when.py 15000
echo "another release takes over, and then a machine is killed"
(cd n1; timeout 300 "$A" upgrade "$D/releases/marrowapp-2.so" --trial 1) > said 2>&1 || { cat said; bad upgrade; }
sleep 1; kill -9 $P2; left 2 1; same 1019 1 3; up 2; same 1019 1 2 3; q 3 say r1 > /dev/null || bad "r1 should be there"
for i in 1 2 3; do eval "kill -9 \$P$i"; done; sleep 0.5
echo "only one may run: a machine stands still for ten seconds"; begin 3
for k in $(seq 12); do q 1 say s$k > /dev/null || bad "s$k"; done; same 12 1 2 3; N=$(on 1 2); [ "$N" -gt 0 ] || bad "machine 2 should have some"
kill -STOP $P2; left 2 1; same 12 1 3; sleep 2; kill -CONT $P2; same 12 1 2 3; python3 -I when.py 15000 5000
python3 -I - <<'X'
import glob
# Two at the same time: one writes between two lines of the other. When the one that stood still wakes it may say one thing more.
w={}
for f in glob.glob('n?/diary.*'):
    for l in open(f):
        p=l.split()
        if len(p)==3: w.setdefault(p[2],[]).append((int(p[0]),int(p[1])))
worst=0
for v in w.values():
    v.sort(); last={}; 
    for t,m in v:
        for o,(a,b) in last.items():
            if o!=m and a<=t<=b: pass
        last.setdefault(m,(t,t)); last[m]=(last[m][0],t)
    runs=[]
    for t,m in v:
        if runs and runs[-1][0]==m and t-runs[-1][2]<2000: runs[-1][2]=t
        else:
            for r in runs:
                if r[0]==m and t-r[2]<2000: r[2]=t; break
            else: runs.append([m,t,t])
    for i,a in enumerate(runs):
        for b in runs[i+1:]:
            if a[0]!=b[0]: worst=max(worst,min(a[2],b[2])-max(a[1],b[1]))
print(f"   the longest that two were there at a time: {worst} ms")
assert worst<1000
X
echo "two of three are gone: the one that is left may not go on by itself"; kill -9 $P1 $P3; sleep 6; [ "$(on 2 2)" = 0 ] || bad "it should have stopped its own"; up 1; up 3; same 12 1 2 3
echo "marrow: ok"
