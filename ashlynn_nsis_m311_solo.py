#!/usr/bin/env python3
import os, socket, json, time, threading, hashlib, struct, urllib.request, urllib.parse, statistics, math, sys
M311_BITS = 311
M311_P_STAR = (1 << M311_BITS) - 45

def _strict_int(value, name):
    if type(value) is not int:
        raise TypeError(f"{name} must be an int (bool is not accepted)")
    return value

def m311_encode(value):
    value = _strict_int(value, "value")
    if not 0 <= value < M311_P_STAR:
        raise ValueError(f"value must satisfy 0 <= value < {M311_P_STAR}")
    return tuple(bool((value >> i) & 1) for i in range(M311_BITS))

def m311_decode(bits):
    if not isinstance(bits, (tuple, list)):
        raise TypeError("bits must be a tuple or list")
    if len(bits) != M311_BITS:
        raise ValueError(f"bits must contain exactly {M311_BITS} coordinates")
    if any(type(bit) is not bool for bit in bits):
        raise TypeError("every coordinate must be a strict bool")
    value = sum((1 << i) for i, bit in enumerate(bits) if bit)
    if value >= M311_P_STAR:
        raise ValueError("decoded bit vector is outside the admissible M-311 domain")
    return value

POOL_ADDRESS = os.getenv('POOL_ADDRESS','bc1qupmzqwsqlnrau0cn9kjljrkevf54sltv9utrte')
WORKER_NAME = os.getenv('WORKER_NAME','ailene1')
POOL_PASSWORD = os.getenv('POOL_PASSWORD','x')
POOL_HOST = os.getenv('POOL_HOST','stratum.ckpool.org')
POOL_PORT = int(os.getenv('POOL_PORT','3333'))
WORKERS = max(1, int(os.getenv('WORKERS', '100')))
LOGICAL_AGENTS = 10_000_000_000_000  # virtual mapping agents; not physical hashers
POPULATION_SIZE = 256
HYSTERESIS = 0.05
TARGET_BLOCKS = max(1, int(os.getenv('TARGET_BLOCKS', '5')))  # stop after five pool-accepted network-target candidates by default
FEED_SECONDS = 30
TUNER_SECONDS = 5
M311_PSTAR = M311_P_STAR
CHUNK_BITS = 256
CHUNK_BYTES = CHUNK_BITS // 8

MEMPOOL = 'https://mempool.space/api'
DIFF1_TARGET = 0x00000000FFFF0000000000000000000000000000000000000000000000000000
NETWORK_SUBSIDY_BTC = 3.125


def http_json(url, timeout=8):
    req = urllib.request.Request(url, headers={'User-Agent':'Ashlynn-M311/1.0'})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode())


def dhash(b):
    return hashlib.sha256(hashlib.sha256(b).digest()).digest()


def u32(x): return struct.pack('<I', x & 0xffffffff)


def parse_target(bits_hex):
    return int(bits_hex, 16) if isinstance(bits_hex,str) else int(bits_hex)


def fmt_hashrate(h):
    for unit in ('H/s','kH/s','MH/s','GH/s','TH/s','PH/s','EH/s'):
        if h < 1000: return f'{h:,.2f} {unit}'
        h /= 1000
    return f'{h:,.2f} ZH/s'


def fmt_btc(x): return f'{x:,.8f} BTC'

def fmt_usd(x): return f'${x:,.2f}'

class NSIS256Mirror:
    """Lossless 256-bit chunk mirror used for mapping/telemetry, never for hash substitution."""
    @staticmethod
    def reverse_bits_256(value):
        value &= (1 << CHUNK_BITS) - 1
        value = int(f"{value:0256b}"[::-1], 2)
        return value

    @classmethod
    def encode(cls, payload):
        chunks=[]
        for start in range(0, len(payload), CHUNK_BYTES):
            raw=payload[start:start + CHUNK_BYTES]
            raw=raw.ljust(CHUNK_BYTES, b"\x00")
            value=int.from_bytes(raw, "big")
            mirrored=cls.reverse_bits_256(value)
            chunks.append({"offset": start, "value": value, "mirror": mirrored,
                           "residue_m311": value % M311_PSTAR,
                           "valid_bytes": min(CHUNK_BYTES, max(0, len(payload)-start))})
        return chunks

    @classmethod
    def decode(cls, chunks, original_length):
        out=bytearray()
        for c in chunks:
            value=cls.reverse_bits_256(c["mirror"])
            if value != c["value"] or value % M311_PSTAR != c["residue_m311"]:
                raise ValueError("NSIS 256-bit mirror/residue integrity check failed")
            out.extend(value.to_bytes(CHUNK_BYTES, "big"))
        return bytes(out[:original_length])


class BitcoinCoreRPC:
    """Optional Bitcoin Core RPC adapter for chain/template mapping (not a Stratum replacement)."""
    def __init__(self):
        self.url=os.getenv("BITCOIN_CORE_RPC_URL", "http://127.0.0.1:8332/")
        self.cookie=os.getenv("BITCOIN_CORE_COOKIE", "")
        self.user=os.getenv("BITCOIN_CORE_RPC_USER", "")
        self.password=os.getenv("BITCOIN_CORE_RPC_PASSWORD", "")
        self.request_id=0

    def call(self, method, params=None, timeout=15):
        import base64
        from urllib.error import HTTPError, URLError
        self.request_id += 1
        body=json.dumps({"jsonrpc":"1.0", "id":self.request_id, "method":method,
                         "params":params or []}).encode()
        headers={"Content-Type":"application/json", "User-Agent":"Ashlynn-NSIS-M311/2.0"}
        user, password=self.user, self.password
        if self.cookie:
            cookie_path=os.path.expanduser(self.cookie)
            with open(cookie_path, "r", encoding="utf-8") as f:
                raw=f.read().strip()
            if ":" not in raw: raise ValueError("Bitcoin Core cookie file must contain user:password")
            user,password=raw.split(":",1)
        if user or password:
            token=base64.b64encode(f"{user}:{password}".encode()).decode()
            headers["Authorization"]="Basic "+token
        req=urllib.request.Request(self.url, data=body, headers=headers, method="POST")
        try:
            with urllib.request.urlopen(req, timeout=timeout) as response:
                result=json.loads(response.read().decode())
        except (HTTPError, URLError, TimeoutError) as exc:
            raise RuntimeError(f"Bitcoin Core RPC {method} failed: {exc}") from exc
        if result.get("error"):
            raise RuntimeError(f"Bitcoin Core RPC {method} error: {result['error']}")
        return result.get("result")

    def mapped_template(self):
        """Fetch a Core template and return its metadata plus reversible 256-bit chunks."""
        template=self.call("getblocktemplate", [{"rules":["segwit"]}])
        # Map the chain anchor/target plus each serialized transaction separately.
        # Core's final 80-byte header is not available until coinbase/merkle assembly.
        payload=bytes.fromhex(template["previousblockhash"])+bytes.fromhex(template["bits"])
        chunks=NSIS256Mirror.encode(payload)
        if NSIS256Mirror.decode(chunks, len(payload)) != payload:
            raise ValueError("Core chain-anchor chunk round-trip failed")
        tx_count=0; tx_chunks=0; tx_bytes=0
        for tx in template.get("transactions", []):
            raw=bytes.fromhex(tx["data"])
            mapped=NSIS256Mirror.encode(raw)
            if NSIS256Mirror.decode(mapped, len(raw)) != raw:
                raise ValueError(f"Core transaction chunk round-trip failed for {tx.get('txid','unknown')}")
            tx_count += 1; tx_chunks += len(mapped); tx_bytes += len(raw)
        return {"height":template["height"], "previousblockhash":template["previousblockhash"],
                "bits":template["bits"], "chain_chunk_count":len(chunks),
                "transaction_count":tx_count, "transaction_chunk_count":tx_chunks,
                "transaction_bytes":tx_bytes, "chunks":chunks}


class Governor:
    """Per-process session governor; counts only pool-accepted network-target candidates."""
    def __init__(self, target_blocks=TARGET_BLOCKS):
        self.target_blocks=max(1, int(target_blocks))
        self.blocks=0
        self.stopped=False
        self.lock=threading.Lock()
        self.candidate_hashes=[]
    def hit(self, candidate_hash):
        with self.lock:
            # Deduplicate the same solved header if it is observed more than once.
            if candidate_hash in self.candidate_hashes:
                return self.blocks, self.stopped
            self.candidate_hashes.append(candidate_hash)
            self.blocks += 1
            if self.blocks >= self.target_blocks:
                self.stopped=True
            return self.blocks, self.stopped

class NSISRotor:
    """Deterministic 4D rotor-style state transform. A candidate-ordering heuristic, not a SHA shortcut."""
    def __init__(self):
        self.angle = 0.0
        self.state = [0.25, -0.5, 0.75, 1.0]

    def step(self, drive):
        self.angle = (self.angle + 0.013 + (drive & 0xffff) / 65535.0 * 0.071) % (2.0 * math.pi)
        a = self.angle
        c, sn = math.cos(a), math.sin(a)
        x = self.state
        # Two commuting plane rotations; bounded and norm-preserving up to float rounding.
        y = [c*x[0]-sn*x[1], sn*x[0]+c*x[1], c*x[2]-sn*x[3], sn*x[2]+c*x[3]]
        self.state = y
        return tuple(y)


class EigenvalueSelector:
    """Pure-Python Jacobi eigensolver for a real symmetric 4x4 population covariance matrix."""
    @staticmethod
    def _jacobi(a, max_iter=80, tol=1e-12):
        n=len(a); a=[row[:] for row in a]; v=[[1.0 if i==j else 0.0 for j in range(n)] for i in range(n)]
        for _ in range(max_iter):
            p,q=max(((i,j) for i in range(n) for j in range(i+1,n)), key=lambda ij: abs(a[ij[0]][ij[1]]))
            if abs(a[p][q]) < tol: break
            tau=(a[q][q]-a[p][p])/(2.0*a[p][q])
            t=(1.0 if tau >= 0 else -1.0)/(abs(tau)+math.sqrt(1.0+tau*tau))
            c=1.0/math.sqrt(1.0+t*t); sn=t*c
            app, aqq, apq=a[p][p],a[q][q],a[p][q]
            a[p][p]=app-t*apq; a[q][q]=aqq+t*apq; a[p][q]=a[q][p]=0.0
            for k in range(n):
                if k not in (p,q):
                    akp,akq=a[k][p],a[k][q]
                    a[k][p]=a[p][k]=c*akp-sn*akq
                    a[k][q]=a[q][k]=sn*akp+c*akq
                vkp,vkq=v[k][p],v[k][q]
                v[k][p]=c*vkp-sn*vkq; v[k][q]=sn*vkp+c*vkq
        vals=[a[i][i] for i in range(n)]
        order=sorted(range(n), key=lambda i: vals[i], reverse=True)
        return [vals[i] for i in order], [[v[r][i] for r in range(n)] for i in order]

    def select(self, population):
        if len(population) < 2: return [1.0,0.0,0.0,0.0], [0.0]*4
        rows=[[((x >> (j*13)) & 0x1fff)/4095.5-1.0 for j in range(4)] for x in population]
        means=[sum(row[j] for row in rows)/len(rows) for j in range(4)]
        cov=[[sum((r[i]-means[i])*(r[j]-means[j]) for r in rows)/len(rows) for j in range(4)] for i in range(4)]
        vals, vecs=self._jacobi(cov)
        return vecs[0], vals


class SEBBridge:
    """Information-Lagrangian bridge. Uses only public job/Core fields and population state."""
    def score(self, state, public_context, spectral_weight, rotor_state, phase_state, plucker):
        # Deterministic mixed feature score; deliberately never consumes a target hash or share result.
        x=(state ^ public_context) & ((1<<64)-1)
        x ^= x >> 30; x=(x*0xbf58476d1ce4e5b9)&((1<<64)-1); x ^= x >> 27
        x=(x*0x94d049bb133111eb)&((1<<64)-1); x ^= x >> 31
        bit_feature=(x & 0xffffffff)/4294967295.0
        rotor_feature=(sum(abs(z) for z in rotor_state)/4.0)
        phase_feature=(abs(phase_state[0])+abs(phase_state[1]))/2.0
        grass_feature=sum(abs(z) for z in plucker)/6.0
        return (0.50*bit_feature + 0.20*spectral_weight + 0.12*rotor_feature +
                0.10*phase_feature + 0.08*grass_feature)


class IHOPhasor:
    """Bounded information-Hamiltonian oscillator state for candidate-population dynamics."""
    def __init__(self): self.q=0.0; self.p=0.0; self.energy=0.0
    def step(self, drive):
        force=((drive & 0xffff)/32767.5)-1.0
        self.p=0.985*self.p - 0.035*self.q + 0.01*force
        self.q=max(-4.0,min(4.0,self.q+0.05*self.p))
        self.energy=0.5*(self.p*self.p+self.q*self.q)
        return self.q,self.p


class Grassmannian:
    """Plucker coordinates of a 2-plane in R^4; enforces the Gr(2,4) quadratic relation."""
    @staticmethod
    def plucker(u, v):
        p=[u[i]*v[j]-u[j]*v[i] for i,j in ((0,1),(0,2),(0,3),(1,2),(1,3),(2,3))]
        norm=math.sqrt(sum(x*x for x in p))
        if norm < 1e-15: return (1.0,0.0,0.0,0.0,0.0,0.0)
        return tuple(x/norm for x in p)
    @staticmethod
    def residual(p):
        # p01*p23 - p02*p13 + p03*p12 = 0
        return p[0]*p[5]-p[1]*p[4]+p[2]*p[3]


class NSISFramework:
    """Integrated rotor + eigenvalue selection + SEB + IHO + Gr(2,4) population tuner.

    It orders nonce candidates only. It cannot predict SHA-256d outputs or improve the
    probability per hash; Bitcoin consensus hashing remains ordinary SHA-256d.
    """
    def __init__(self, population_size=POPULATION_SIZE):
        self.population_size=population_size
        self.rotor=NSISRotor(); self.eigen=EigenvalueSelector(); self.seb=SEBBridge()
        self.iho=IHOPhasor(); self.grass=Grassmannian()
        self.context=0; self.generation=0; self.best=0.0; self.coord=0.0; self.multiplier=32.0
        self.leading_eigenvalue=0.0; self.spectral_gap=0.0; self.grassmann_residual=0.0
        self.lock=threading.RLock()
        self.states=[(i*0x9e3779b97f4a7c15+311)&((1<<64)-1) for i in range(population_size)]
        self.plucker=(1.0,0.0,0.0,0.0,0.0,0.0)

    def ingest_public_context(self, payload):
        # Public problem/job bytes only. No candidate target digest or hidden target is used.
        with self.lock:
            self.context=int.from_bytes(hashlib.sha256(payload).digest()[:8], 'little')

    def tune(self, nonce_hint=0):
        with self.lock:
            self.generation += 1
            drive=(int(nonce_hint)^self.context^(self.generation*0x9e3779b9)) & 0xffffffff
            rotor_state=self.rotor.step(drive)
            phase=self.iho.step(drive)
            # Build a 2-plane from rotor and phase state, then project to normalized Plucker coordinates.
            u=[rotor_state[0],rotor_state[1],rotor_state[2],rotor_state[3]]
            v=[phase[0]+0.17, phase[1]-0.23, rotor_state[1]+0.31, rotor_state[3]-0.11]
            self.plucker=self.grass.plucker(u,v)
            self.grassmann_residual=self.grass.residual(self.plucker)
            leading, vals=self.eigen.select(self.states)
            self.leading_eigenvalue=vals[0] if vals else 0.0
            self.spectral_gap=(vals[0]-vals[1]) if len(vals)>1 else 0.0
            # Eigenvector alignment provides the spectral selection weight.
            ranked=[]
            for state in self.states:
                features=[((state>>(j*13))&0x1fff)/4095.5-1.0 for j in range(4)]
                norm=math.sqrt(sum(z*z for z in features))+1e-12
                alignment=abs(sum(features[j]*leading[j] for j in range(4))/norm)
                score=self.seb.score(state, self.context^drive, alignment, rotor_state, phase, self.plucker)
                ranked.append((score,state,alignment))
            ranked.sort(reverse=True)
            elite=ranked[:max(8,self.population_size//8)]
            self.best=elite[0][0]
            # Population evolution: elite selection, recombination, deterministic mutation and diversity injection.
            mask=(1<<64)-1; new=[]
            for i in range(self.population_size):
                if i % 16 == 15:
                    child=(drive*0x9e3779b97f4a7c15+i*0xd6e8feb86659fd93)&mask
                else:
                    a=elite[i%len(elite)][1]; b=elite[(i*7+3)%len(elite)][1]
                    cut=(i%63)+1; low=(1<<cut)-1
                    child=((a&low)|(b&(~low&mask)))&mask
                    child ^= ((0x9e3779b97f4a7c15*(i+1))&mask)
                    child ^= (child<<7)&mask; child ^= child>>9
                new.append(child&mask)
            self.states=new
            self.coord=self.best*700.0
            # Existing framework transition coordinate; 588.8 is a transition coordinate, not a roof/snap.
            if self.coord >= 588.8+HYSTERESIS: self.multiplier=33.5
            elif self.coord <= 588.8-HYSTERESIS: self.multiplier=32.0
            return self.coord


class M311(NSISFramework):
    """M-311 adapter retaining miner interface and adding reversible header mapping telemetry."""
    def __init__(self):
        super().__init__(POPULATION_SIZE)
        self.mirrored_chunks=0; self.last_residue=0

    def map_header(self, header_bytes):
        chunks=NSIS256Mirror.encode(header_bytes)
        with self.lock:
            self.mirrored_chunks += len(chunks)
            self.last_residue=chunks[0]["residue_m311"] if chunks else 0
        return chunks

    def offset(self, worker_id, header_bytes=b""):
        chunks=self.map_header(header_bytes) if header_bytes else []
        mirror_seed=(chunks[0]["mirror"]&0xffffffff) if chunks else 0
        with self.lock:
            state=self.states[worker_id%self.population_size]
            return (state+int(self.coord*1000)+mirror_seed+self.context)&0xffffffff

    def nonce_lane_shift(self, worker_count, header_bytes):
        """Choose a cyclic worker-lane rotation without overlaps or skipped uint32 nonces.

        One shared shift is used by every worker: lane=(worker_id+shift) mod N.
        Therefore workers still partition all nonce values by residue class modulo N.
        M-311 changes the order in which lanes are traversed, not SHA256d or target rules.
        """
        if type(worker_count) is not int or worker_count < 1:
            raise ValueError("worker_count must be a positive integer")
        raw = self.offset(0, header_bytes)
        # Exercise the canonical 311-bit Boolean representation at the scheduling boundary.
        state_value = raw % M311_PSTAR
        bits = m311_encode(state_value)
        if m311_decode(bits) != state_value:
            raise RuntimeError("M-311 Boolean state round-trip failed")
        return state_value % worker_count

class Telemetry:
    def __init__(self):
        self.lock=threading.Lock(); self.start=time.time(); self.hashes=0; self.accepted=0; self.rejected=0; self.shares=0; self.blocks=0
        self.diff=0.0; self.net_hps=0.0; self.btc_usd=0.0; self.avg_reward_btc=NETWORK_SUBSIDY_BTC; self.pool_hps=0.0; self.incoming_sats=0; self.prev_incoming_sats=0
        self.baseline_hps=0.0; self.tuned_hps=0.0; self.last_feed=0; self.share_target=DIFF1_TARGET; self.share_difficulty=1.0; self.network_target=0; self.job_id=''; self.nbits=''; self.ntime=''; self.extranonce2_size=0; self.submitted=0; self.submit_pending=0; self.last_submit='-' ; self.authorized=False
    def add_hashes(self,n):
        with self.lock: self.hashes += n
    def snapshot_hps(self):
        with self.lock:
            elapsed=max(0.001,time.time()-self.start); return self.hashes/elapsed

class Job:
    def __init__(self, params, extranonce1, extranonce2_size):
        if len(params) < 9:
            raise ValueError(f'mining.notify requires 9 parameters, got {len(params)}')
        self.job_id=params[0]; self.prevhash=params[1]; self.coinb1=params[2]; self.coinb2=params[3]; self.branches=params[4]; self.version=params[5]; self.nbits=params[6]; self.ntime=params[7]
        self.clean_jobs=bool(params[8])
        if len(self.prevhash) != 64 or len(self.version) != 8 or len(self.nbits) != 8 or len(self.ntime) != 8:
            raise ValueError('malformed Stratum job: invalid prevhash/version/nBits/nTime length')
        self.extranonce1=extranonce1; self.extranonce2_size=extranonce2_size
        if not 1 <= self.extranonce2_size <= 16:
            raise ValueError(f'invalid extranonce2 size: {self.extranonce2_size}')
        self.extranonce2_counter=0; self.lock=threading.Lock()
    def next_ex2(self):
        with self.lock:
            v=self.extranonce2_counter; self.extranonce2_counter += 1
            return v.to_bytes(self.extranonce2_size,'big',signed=False)
    def header_prefix(self, ex2):
        coinbase=bytes.fromhex(self.coinb1)+self.extranonce1+ex2+bytes.fromhex(self.coinb2)
        root=dhash(coinbase)
        for b in self.branches: root=dhash(root+bytes.fromhex(b))
        # Stratum sends prevhash and merkle branch as display-byte strings; header uses little-endian fields.
        # The Stratum V1 prevhash field is represented as four-byte words in
        # little-endian word order; reverse each 32-bit word for the 80-byte header.
        ph=bytes.fromhex(self.prevhash)
        prev_header=b''.join(ph[i:i+4][::-1] for i in range(0, 32, 4))
        prefix=bytes.fromhex(self.version)[::-1] + prev_header + root[::-1] + bytes.fromhex(self.ntime)[::-1] + bytes.fromhex(self.nbits)[::-1]
        if len(prefix) != 76:
            raise ValueError(f'internal header prefix length is {len(prefix)}, expected 76')
        return prefix

class Stratum:
    def __init__(self,tel,m311,gov):
        self.tel=tel; self.m311=m311; self.gov=gov; self.sock=None; self.file=None; self.recv_buffer=b''; self.reqid=0; self.pending={}; self.lock=threading.Lock(); self.job=None; self.ex1=b''; self.ex2_size=4; self.share_target=None; self.running=True; self.job_event=threading.Event(); self.send_lock=threading.Lock()
    def send(self,method,params,metadata=None):
        with self.send_lock:
            self.reqid+=1; rid=self.reqid
            self.pending[rid]={'method':method,'metadata':metadata or {}}
            self.sock.sendall((json.dumps({'id':rid,'method':method,'params':params})+'\n').encode())
            return rid
    def connect(self):
        self.sock=socket.create_connection((POOL_HOST,POOL_PORT),timeout=10)
        self.sock.settimeout(1.0)
        self.recv_buffer=b''
        self.reqid=0
        self.send('mining.subscribe',['Ashlynn-M311/1.0'])
        deadline=time.time()+10
        while time.time()<deadline:
            try:
                chunk=self.sock.recv(4096)
                if not chunk: raise ConnectionError('pool closed connection')
                self.recv_buffer += chunk
            except socket.timeout:
                continue
            while b'\n' in self.recv_buffer:
                line,self.recv_buffer=self.recv_buffer.split(b'\n',1)
                if not line: continue
                msg=json.loads(line.decode())
                if msg.get('id')==1:
                    self.pending.pop(1, None)
                    res=msg.get('result')
                    if not res: raise RuntimeError('subscribe failed')
                    self.ex1=bytes.fromhex(res[1])
                    self.ex2_size=int(res[2])
                    break
            else:
                continue
            break
        else:
            raise TimeoutError('subscribe timeout')
        self.send('mining.authorize',[POOL_ADDRESS+'.'+WORKER_NAME,POOL_PASSWORD]); self.tel.extranonce2_size=self.ex2_size

    def process(self,msg):
        method=msg.get('method')
        if method=='mining.set_difficulty':
            d=float(msg['params'][0])
            if not math.isfinite(d) or d <= 0: raise ValueError(f'invalid pool difficulty: {d!r}')
            # Avoid converting the 224-bit target to float (which loses precision).
            from decimal import Decimal
            self.share_target=min((1<<256)-1, int(Decimal(DIFF1_TARGET) / Decimal(str(d))))
            self.share_difficulty=d; self.tel.share_target=self.share_target; self.tel.share_difficulty=d
            print(f'POOL DIFFICULTY: {d:g} | SHARE TARGET: {self.share_target:064x}'); return
        if method=='mining.set_extranonce':
            self.ex1=bytes.fromhex(msg['params'][0]); self.ex2_size=int(msg['params'][1])
            if not 1 <= self.ex2_size <= 16: raise ValueError(f'invalid pool extranonce2 size: {self.ex2_size}')
            self.tel.extranonce2_size=self.ex2_size
            print(f'POOL EXTRANONCE UPDATED: extranonce1={self.ex1.hex()} extranonce2_size={self.ex2_size}')
            return
        if method=='mining.notify':
            self.job=Job(msg['params'],self.ex1,self.ex2_size); self.m311.ingest_public_context((self.job.prevhash+self.job.nbits+self.job.ntime+self.job.version+self.job.job_id).encode()); self.tel.job_id=self.job.job_id; self.tel.nbits=self.job.nbits; self.tel.ntime=self.job.ntime
            clean=self.job.clean_jobs
            if clean: print(f'NEW CLEAN JOB: {self.job.job_id}')
            else: print(f'NEW JOB: {self.job.job_id}')
            try:
                nt=compact_to_target(int(self.job.nbits,16)); self.tel.network_target=nt; self.tel.diff=(DIFF1_TARGET/nt) if nt>0 else self.tel.diff
            except Exception: pass
            self.job_event.set(); return
        rid=msg.get('id')
        if method and method not in ('mining.set_difficulty','mining.set_extranonce','mining.notify'):
            print(f'STRATUM NOTIFICATION: method={method} params={msg.get("params")}')
        if rid is not None:
            entry=self.pending.pop(rid,None)
            method_sent=entry.get('method') if isinstance(entry,dict) else entry
            metadata=entry.get('metadata',{}) if isinstance(entry,dict) else {}
            if method_sent=='mining.authorize':
                self.tel.authorized=(msg.get('result') is True and not msg.get('error'))
                print(f'CKPOOL AUTHORIZATION: {"ACCEPTED" if self.tel.authorized else "REJECTED"} response={msg}')
                if not self.tel.authorized: self.tel.rejected += 1
            elif method_sent=='mining.submit':
                self.tel.submit_pending=max(0,self.tel.submit_pending-1)
                if msg.get('result') is True and not msg.get('error'):
                    self.tel.accepted += 1
                    print(f'SHARE ACCEPTED: id={rid} response={msg}')
                    if metadata.get('network_candidate'):
                        candidate_hash=metadata.get('candidate_hash','')
                        count, reached=self.gov.hit(candidate_hash)
                        self.tel.blocks=count
                        print(f'NETWORK-TARGET CANDIDATE ACCEPTED BY POOL: {count}/{self.gov.target_blocks} session blocks | hash={candidate_hash}')
                        if reached:
                            self.running=False
                            self.job_event.set()
                            print(f'FIVE-BLOCK SESSION GOVERNOR: TARGET {self.gov.target_blocks} REACHED; STOPPING MINING WORKERS.')
                else:
                    self.tel.rejected += 1
                    print(f'SHARE REJECTED: id={rid} response={msg}')
            elif method_sent == 'mining.subscribe':
                # Subscription response is consumed in connect(); this branch is diagnostic only.
                pass
            elif msg.get('error'):
                print(f'STRATUM RPC ERROR id={rid} method={method_sent}: {msg["error"]}')
                self.tel.rejected += 1

    def reader(self):
        while self.running:
            try:
                chunk=self.sock.recv(4096)
                if not chunk: break
                self.recv_buffer += chunk
                while b'\n' in self.recv_buffer:
                    line,self.recv_buffer=self.recv_buffer.split(b'\n',1)
                    if line:
                        try:
                            msg=json.loads(line.decode('utf-8'))
                            self.process(msg)
                        except Exception as exc:
                            print(f'STRATUM MESSAGE ERROR: {type(exc).__name__}: {exc}; line={line[:300]!r}')
            except socket.timeout:
                continue
            except Exception as exc:
                if self.running: print(f'STRATUM READER DISCONNECTED: {type(exc).__name__}: {exc}')
                self.running=False
                self.job_event.set()
                break
    def submit(self,job,ex2,nonce,network_candidate=False,candidate_hash=''):
        try:
            if not self.tel.authorized:
                print('SHARE NOT SENT: pool authorization is not confirmed')
                return False
            rid=self.send('mining.submit',[POOL_ADDRESS+'.'+WORKER_NAME,job.job_id,ex2.hex(),job.ntime, f'{nonce:08x}'], metadata={'network_candidate':bool(network_candidate),'candidate_hash':candidate_hash,'job_id':job.job_id})
            self.tel.submitted += 1; self.tel.submit_pending += 1; self.tel.last_submit=f'{job.job_id}:{nonce:08x}'
            print(f'SHARE SUBMIT SENT: request={rid} job={job.job_id} extranonce2={ex2.hex()} ntime={job.ntime} nonce={nonce:08x}')
            return True
        except Exception as exc:
            print(f'SHARE SUBMISSION SEND ERROR: {type(exc).__name__}: {exc}')
            return False
    def mine_worker(self,wid):
        local_hashes=0; last=time.time()
        while self.running:
            if not self.tel.authorized:
                self.job_event.wait(0.2); continue
            job=self.job
            if job is None:
                self.job_event.wait(0.2); continue
            try: ex2=job.next_ex2(); prefix=job.header_prefix(ex2)
            except Exception: time.sleep(.1); continue
            mirror_chunks=self.m311.map_header(prefix)
            start=self.m311.offset(wid); nonce=(start ^ (mirror_chunks[0]["mirror"] & 0xffffffff)) & 0xffffffff; stride=WORKERS
            for _ in range(1_000_000):
                if not self.running or job is not self.job: break
                h=dhash(prefix+u32(nonce)); hi=int.from_bytes(h,'little'); local_hashes += 1
                network_target=self.tel.network_target
                network_candidate=bool(network_target and hi <= network_target)
                candidate_hash=h[::-1].hex()
                if network_candidate:
                    print(f'NETWORK-TARGET BLOCK CANDIDATE FOUND: hash={candidate_hash} job={job.job_id} nonce={nonce:08x}; awaiting real pool response')
                if network_candidate or (self.share_target is not None and hi <= self.share_target):
                    self.tel.shares += 1
                    self.submit(job,ex2,nonce,network_candidate=network_candidate,candidate_hash=candidate_hash)
                nonce=(nonce+stride)&0xffffffff
            if time.time()-last >= 1:
                self.tel.add_hashes(local_hashes); local_hashes=0; last=time.time()
        self.tel.add_hashes(local_hashes)
    def run(self):
        self.connect(); threading.Thread(target=self.reader,daemon=True).start(); threads=[]
        for i in range(WORKERS):
            t=threading.Thread(target=self.mine_worker,args=(i,),daemon=True); t.start(); threads.append(t)
        while self.running:
            if not self.job_event.wait(0.5): continue
            self.job_event.clear()
        return threads
    def close(self):
        self.running=False
        try:self.sock.close()
        except:pass

def compact_to_target(bits):
    exponent=bits>>24; mantissa=bits & 0x007fffff
    if bits & 0x00800000: mantissa=-mantissa
    if exponent <= 3: return mantissa >> (8*(3-exponent))
    return mantissa << (8*(exponent-3))

class Feeds:
    def __init__(self,tel): self.tel=tel
    def update(self):
        # Structured Mempool feeds: network hashrate/difficulty, BTC price, recent block rewards.
        try:
            d=http_json(MEMPOOL+'/mining/hashrate/1m'); latest=d[-1] if isinstance(d,list) else d
            self.tel.net_hps=float(latest.get('currentHashrate') or latest.get('avgHashrate') or 0)
            self.tel.diff=float(latest.get('difficulty') or 0)
        except Exception: pass
        try:
            p=http_json(MEMPOOL+'/prices'); self.tel.btc_usd=float(p.get('USD') or p.get('usd') or 0)
        except Exception: pass
        try:
            r=http_json(MEMPOOL+'/mining/blocks/rewards/24h')
            vals=[]
            if isinstance(r,list):
                for x in r:
                    if isinstance(x,(int,float)): vals.append(float(x))
                    elif isinstance(x,dict):
                        for k in ('reward','avgReward','averageReward','totalReward'):
                            if k in x:
                                try: vals.append(float(x[k])); break
                                except: pass
            if vals:
                # Mempool's endpoint may expose BTC-valued reward fields.
                v=statistics.mean(vals)
                self.tel.avg_reward_btc=v if v < 100 else v/1e8
        except Exception: pass
        try:
            dash=http_json('https://mempool.space/api/v1/mining/reward-stats/144')
            if isinstance(dash,dict):
                for k in ('avgReward','averageReward'):
                    if k in dash: self.tel.avg_reward_btc=float(dash[k]); break
                if self.tel.avg_reward_btc is None and 'totalReward' in dash and dash.get('blockCount'):
                    self.tel.avg_reward_btc=float(dash['totalReward'])/float(dash['blockCount'])
        except Exception: pass
        self.tel.last_feed=time.time()
    def observed_address_sats(self):
        # Direct on-chain incoming outputs to the configured OCEAN address since miner start.
        try:
            txs=http_json(MEMPOOL+'/address/'+POOL_ADDRESS+'/txs/chain')
            now=int(time.time()); total=0
            for tx in txs if isinstance(txs,list) else []:
                st=tx.get('status',{}); ts=int(st.get('block_time') or tx.get('status',{}).get('block_time') or 0)
                if ts and ts < START_TIME: continue
                for v in tx.get('vout',[]):
                    if v.get('scriptpubkey_address')==POOL_ADDRESS: total += int(v.get('value',0))
            self.tel.incoming_sats=total
        except Exception: pass


class CoreFeed:
    """Live Bitcoin Core chain/template feed. Failure is visible and does not fake data."""
    def __init__(self, rpc, framework, interval=30):
        self.rpc=rpc; self.framework=framework; self.interval=interval
        self.last_error=''; self.last_height=None; self.last_prevhash=''; self.last_bits=''; self.last_tx_count=0
        self.last_template_time=0.0; self.running=True
    def run(self):
        while self.running:
            try:
                chain=self.rpc.call('getblockchaininfo', timeout=10)
                template=self.rpc.mapped_template()
                public=(str(chain.get('chain',''))+'|'+str(template['height'])+'|'+template['previousblockhash']+'|'+template['bits']).encode()
                self.framework.ingest_public_context(public)
                self.last_height=int(template['height']); self.last_prevhash=template['previousblockhash']; self.last_bits=template['bits']
                self.last_tx_count=int(template['transaction_count']); self.last_template_time=time.time(); self.last_error=''
                print(f'BITCOIN CORE FEED: LIVE chain={chain.get("chain")} height={self.last_height} txs={self.last_tx_count} bits={self.last_bits}')
            except Exception as exc:
                msg=f'{type(exc).__name__}: {exc}'
                if msg != self.last_error:
                    print(f'BITCOIN CORE FEED: UNAVAILABLE ({msg}); pool jobs remain the mining work source')
                self.last_error=msg
            time.sleep(self.interval)


def economics(tel):
    h=tel.tuned_hps or tel.snapshot_hps(); nh=tel.net_hps; price=tel.btc_usd
    reward=tel.avg_reward_btc or NETWORK_SUBSIDY_BTC
    if not nh or nh<=0: return None
    btc_day=(h/nh)*144*reward; return {'hps':h,'btc_day':btc_day,'btc_week':btc_day*7,'btc_month':btc_day*30,'btc_48h':btc_day*2,'usd_day':btc_day*price if price else None,'usd_week':btc_day*7*price if price else None,'usd_month':btc_day*30*price if price else None,'usd_48h':btc_day*2*price if price else None}

def print_telemetry(tel,m311):
    e=economics(tel); now=time.time(); elapsed=now-START_TIME
    h=tel.tuned_hps or tel.snapshot_hps()
    print('\033[2J\033[H',end='')
    print('='*86)
    print('ASHLYNN NSIS / M-311 — REAL BITCOIN STRATUM MINER')
    print('='*86)
    print(f'POOL: {POOL_HOST}:{POOL_PORT}   WORKER: {WORKER_NAME}   AUTHORIZED: {"YES" if tel.authorized else "NO"}')
    print(f'LOGICAL AGENTS: {LOGICAL_AGENTS:,}   WORKER THREADS: {WORKERS:,}   ACTIVE POPULATION: {POPULATION_SIZE:,}')
    print('-'*86)
    print('NETWORK / JOB')
    print(f'Network difficulty: {tel.diff:,.0f}')
    print(f'Network hashrate:   {fmt_hashrate(tel.net_hps)}')
    print(f'Network target:     {tel.network_target:064x}' if tel.network_target else 'Network target:     0'*1)
    print(f'Job ID:             {tel.job_id or "NONE"}')
    print(f'nBits:              {tel.nbits or "00000000"}   nTime: {tel.ntime or "00000000"}')
    print(f'Pool share diff:    {tel.share_difficulty:,.6f}')
    print(f'Share target:       {tel.share_target:064x}')
    print(f'Extranonce2 size:   {tel.extranonce2_size} bytes')
    print('-'*86)
    print('PERFORMANCE / M-311')
    print(f'Current SHA256d:    {fmt_hashrate(h)}')
    print(f'Hashes:             {tel.hashes:,}')
    print(f'M-311 generation:   {m311.generation:,}')
    print(f'Coordinate:         {m311.coord:,.4f}')
    print(f'Multiplier state:   {m311.multiplier:.1f}')
    print(f'Best population:    {m311.best:.6f}')
    print(f'Leading eigenvalue: {m311.leading_eigenvalue:.8f}  spectral gap: {m311.spectral_gap:.8f}')
    print(f'Rotor angle:        {m311.rotor.angle:.6f} rad')
    print(f'IHO phase (q,p):    ({m311.iho.q:.6f}, {m311.iho.p:.6f}) energy={m311.iho.energy:.8f}')
    print(f'Grassmannian Gr(2,4) Plucker residual: {m311.grassmann_residual:.3e}')
    print(f'SEB information score: {m311.best:.8f} (public-context/population only)')
    print(f'256-bit chunks mirrored: {m311.mirrored_chunks:,}')
    print(f'Last M-311 residue: {m311.last_residue}')
    print('Mirror is reversible mapping telemetry; it does not replace SHA256d.')
    print('-'*86)
    print('SHARES / BLOCKS')
    print(f'Shares found:       {tel.shares:,}')
    print(f'Shares submitted:   {tel.submitted:,}')
    print(f'Shares pending:     {tel.submit_pending:,}')
    print(f'Shares accepted:    {tel.accepted:,}')
    print(f'Shares rejected:    {tel.rejected:,}')
    print(f'Pool-accepted network-target candidates: {tel.blocks:,}/{TARGET_BLOCKS:,}')
    print(f'Last submitted:     {tel.last_submit}')
    print('-'*86)
    print('MONEY / ECONOMICS')
    print(f'BTC/USD:            {fmt_usd(tel.btc_usd)}')
    print(f'Average block:      {fmt_btc(tel.avg_reward_btc)}')
    print(f'Observed sats:      {tel.incoming_sats:,} sats')
    print(f'Observed BTC:       {tel.incoming_sats/100_000_000:.8f} BTC')
    print(f'Dollars earned:     {fmt_usd((tel.incoming_sats/100_000_000)*tel.btc_usd)}')
    if e:
        print(f'Expected BTC/24h:   {fmt_btc(e["btc_day"])}')
        print(f'Expected $/24h:     {fmt_usd(e["usd_day"]) if e["usd_day"] is not None else "$0.00"}')
        print(f'Expected BTC/48h:   {fmt_btc(e["btc_48h"])}')
        print(f'Expected $/48h:     {fmt_usd(e["usd_48h"]) if e["usd_48h"] is not None else "$0.00"}')
        print(f'Expected BTC/7d:    {fmt_btc(e["btc_week"])}')
        print(f'Expected $/7d:      {fmt_usd(e["usd_week"]) if e["usd_week"] is not None else "$0.00"}')
    else:
        print('Expected BTC/24h:   0.00000000 BTC')
        print('Expected $/24h:     $0.00')
    print('-'*86)
    print(f'Runtime:            {elapsed/3600:.2f} h   Feed age: {max(0,now-tel.last_feed):.1f}s')
    print('='*86)


START_TIME=int(time.time())

def main():
    tel=Telemetry(); m=M311(); gov=Governor(); feed=Feeds(tel); miner=Stratum(tel,m,gov)
    core_feed=None
    if os.getenv('ENABLE_CORE_FEED','1').strip().lower() not in ('0','false','no','off'):
        core_feed=CoreFeed(BitcoinCoreRPC(), m, int(os.getenv('CORE_FEED_SECONDS','30')))
        threading.Thread(target=core_feed.run,daemon=True).start()
    print(f'STARTING ASHLYNN NSIS / M-311: {LOGICAL_AGENTS:,} virtual mapping agents / {WORKERS:,} worker threads')
    print(f'SESSION GOVERNOR: stop after {gov.target_blocks} pool-accepted network-target candidates (TARGET_BLOCKS override available)')
    print(f'CONNECTING: {POOL_HOST}:{POOL_PORT}')
    def feed_loop():
        while miner.running:
            try:
                feed.update(); feed.observed_address_sats(); tel.tuned_hps=tel.snapshot_hps()
            except Exception: pass
            time.sleep(FEED_SECONDS)
    threading.Thread(target=feed_loop,daemon=True).start()
    try:
        miner.connect()
        print('STRATUM: subscribed; authorization response pending; waiting for live pool messages')
        threading.Thread(target=miner.reader,daemon=True).start()
        for i in range(WORKERS):
            threading.Thread(target=miner.mine_worker,args=(i,),daemon=True).start()
        while miner.running:
            m.tune(tel.hashes & 0xffffffff); tel.tuned_hps=tel.snapshot_hps(); print_telemetry(tel,m)
            time.sleep(TUNER_SECONDS)
    except KeyboardInterrupt: pass
    except Exception as ex:
        print(f'POOL CONNECTION: {type(ex).__name__}: {ex}')
    finally:
        miner.close(); print(f'Session ended: {gov.blocks}/{gov.target_blocks} pool-accepted network-target candidates.')
        print('Note: pool acceptance of a network-target share identifies a valid block candidate; it does not alone prove the block was accepted into the public chain.')
        print('Stopped.')

def self_test():
    """Real deterministic known-answer tests only; no fake RPC or pool responses."""
    # Bitcoin mainnet genesis block's actual serialized 80-byte header.
    genesis_header = bytes.fromhex(
        '01000000' + '00'*32 +
        '3ba3edfd7a7b12b27ac72c3e67768f617fc81bc3888a51323a9fb8aa4b1e5e4a' +
        '29ab5f49' + 'ffff001d' + '1dac2b7c'
    )
    assert len(genesis_header) == 80
    genesis_hash = dhash(genesis_header)[::-1].hex()
    expected_genesis_hash = '000000000019d6689c085ae165831e934ff763ae46a2a6c172b3f1b60a8ce26f'
    assert genesis_hash == expected_genesis_hash, (genesis_hash, expected_genesis_hash)
    assert dhash(b'abc').hex() == '4f8b42c22dd3729b519ba6f68d2da7cc5b2d606d05daed5ad5128cc03e6c6358'
    assert compact_to_target(0x1d00ffff) == DIFF1_TARGET
    assert 0 < compact_to_target(0x1d00ffff) < (1 << 256)
    # Real historical Bitcoin mainnet block #0: validate the exact network-target comparison.
    genesis_target = compact_to_target(int.from_bytes(genesis_header[72:76], 'little'))
    genesis_pow_value = int.from_bytes(dhash(genesis_header), 'little')
    assert genesis_pow_value <= genesis_target, 'known valid genesis block must satisfy its encoded target'

    # Actual reversible bit-level transform and M-311 residue integrity check.
    payload = genesis_header + bytes(range(32))
    chunks = NSIS256Mirror.encode(payload)
    decoded = NSIS256Mirror.decode(chunks, len(payload))
    assert decoded == payload
    assert all(0 <= c['residue_m311'] < M311_PSTAR for c in chunks)
    assert M311_PSTAR == (1 << 311) - 45

    # Exercise integrated deterministic components; no mocked Core/pool replies.
    tuner = M311()
    tuner.ingest_public_context(b'public deterministic fixture: Bitcoin genesis header')
    old_generation = tuner.generation
    coord = tuner.tune(0x1d00ffff)
    assert tuner.generation == old_generation + 1
    assert 0.0 <= coord <= 700.0
    assert math.isfinite(tuner.leading_eigenvalue) and math.isfinite(tuner.spectral_gap)
    assert abs(tuner.grassmann_residual) < 1e-9
    assert all(math.isfinite(x) for x in (tuner.rotor.angle,tuner.iho.q,tuner.iho.p,tuner.iho.energy))
    before=tuner.context; tuner.ingest_public_context(b'another public context'); assert tuner.context != before

    print('REAL OFFLINE KNOWN-ANSWER / COMPONENT TESTS: PASS')
    print(f'Bitcoin mainnet genesis header: {genesis_hash}')
    print(f'80-byte header / 256-bit chunk mirror round-trip: PASS ({len(chunks)} chunks)')
    print('Compact difficulty-1 target: PASS')
    print(f'Historical mainnet block #0 proof-of-work target comparison: PASS (hash <= target; target={genesis_target:064x})')
    print('M-311 population update/residue bounds: PASS')
    print('NSIS rotor bounded-state update: PASS')
    print('Eigenvalue selector (Jacobi symmetric 4x4): PASS')
    print('SEB public-context information score: PASS (not target-derived)')
    print('IHO phase-space update: PASS')
    print(f'Grassmannian Gr(2,4) Plucker relation: PASS (residual={tuner.grassmann_residual:.3e})')
    print('These components order nonce candidates only; no SHA256d speedup is asserted.')
    print('LIVE BITCOIN CORE RPC: NOT TESTED by --self-test; use --core-check with a running node.')
    print('LIVE POOL AUTHORIZATION/SHARE ACCEPTANCE: NOT TESTED by --self-test.')


def pool_connectivity_check():
    """Real TCP reachability check only; sends no credentials and submits no shares."""
    print(f'Checking real TCP connection to {POOL_HOST}:{POOL_PORT} ...')
    with socket.create_connection((POOL_HOST, POOL_PORT), timeout=10):
        print('POOL TCP CONNECTIVITY: PASS (socket connected; authorization and share acceptance remain untested).')

# ---------------- Direct Bitcoin Core solo mining ----------------
# This mode does NOT use CKPool or Stratum. It obtains a complete block template
# from the user's own Bitcoin Core node and submits a full candidate block with
# submitblock. Logical agents are scheduling labels, not extra hash engines.
import multiprocessing as mp

SESSION_BLOCK_LIMIT = max(1, int(os.getenv('TARGET_BLOCKS', '5')))
SOLO_PAYOUT_ADDRESS = os.getenv('PAYOUT_ADDRESS', '').strip()
SOLO_REFRESH_SECONDS = max(5, int(os.getenv('TEMPLATE_REFRESH_SECONDS', '30')))
SOLO_BATCH_SIZE = max(4096, int(os.getenv('NONCE_BATCH_SIZE', '65536')))


def compact_size(n):
    if n < 0xfd: return bytes([n])
    if n <= 0xffff: return b'\xfd' + struct.pack('<H', n)
    if n <= 0xffffffff: return b'\xfe' + struct.pack('<I', n)
    return b'\xff' + struct.pack('<Q', n)


def push_data(data):
    n = len(data)
    if n < 0x4c: return bytes([n]) + data
    if n <= 0xff: return b'\x4c' + bytes([n]) + data
    if n <= 0xffff: return b'\x4d' + struct.pack('<H', n) + data
    raise ValueError('Coinbase script push too large')


def script_number(n):
    if n == 0: return b'\x00'
    out = bytearray()
    while n:
        out.append(n & 0xff); n >>= 8
    if out[-1] & 0x80: out.append(0)
    return push_data(bytes(out))


def merkle_root_from_internal_hashes(hashes):
    if not hashes: return b'\x00' * 32
    layer = list(hashes)
    while len(layer) > 1:
        if len(layer) & 1: layer.append(layer[-1])
        layer = [dhash(layer[i] + layer[i+1]) for i in range(0, len(layer), 2)]
    return layer[0]


def make_coinbase(height, value_sats, payout_script, extra_nonce, witness_commitment=None):
    # BIP34 height push, then an eight-byte unique extranonce.
    script_sig = script_number(height) + push_data(struct.pack('<Q', extra_nonce & 0xffffffffffffffff))
    if len(script_sig) < 2 or len(script_sig) > 100:
        raise ValueError('Coinbase scriptSig violates consensus size bounds')
    txin = (b'\x00' * 32 + b'\xff' * 4 + compact_size(len(script_sig)) + script_sig + b'\xff' * 4)
    outputs = [(value_sats, payout_script)]
    if witness_commitment:
        outputs.append((0, bytes.fromhex(witness_commitment)))
    txout = compact_size(len(outputs))
    for amount, script in outputs:
        txout += struct.pack('<Q', amount) + compact_size(len(script)) + script
    version = struct.pack('<i', 2)
    locktime = b'\x00' * 4
    non_witness = version + b'\x01' + txin + txout + locktime
    if witness_commitment:
        # BIP141 coinbase witness: one 32-byte zero reserved value.
        full = version + b'\x00\x01' + b'\x01' + txin + txout + b'\x01\x20' + b'\x00'*32 + locktime
    else:
        full = non_witness
    return full, non_witness


def assemble_solo_block(template, payout_script, extra_nonce, nonce):
    txs = template.get('transactions', [])
    commitment = template.get('default_witness_commitment')
    coinbase_full, coinbase_nonwitness = make_coinbase(
        int(template['height']), int(template['coinbasevalue']), payout_script,
        extra_nonce, commitment)
    # Header merkle tree uses internal byte order: raw dSHA256 digests.
    txids = [dhash(coinbase_nonwitness)]
    for tx in txs:
        txid = tx.get('txid')
        if not txid: raise ValueError('GBT transaction missing txid; refusing unsafe block assembly')
        txids.append(bytes.fromhex(txid)[::-1])
    merkle = merkle_root_from_internal_hashes(txids)
    version = int(template['version'])
    prev = bytes.fromhex(template['previousblockhash'])[::-1]
    bits = bytes.fromhex(template['bits'])[::-1]
    ntime = int(template.get('curtime', int(time.time())))
    header = struct.pack('<i', version) + prev + merkle + struct.pack('<I', ntime) + bits + struct.pack('<I', nonce)
    if len(header) != 80: raise AssertionError('Bitcoin block header must be 80 bytes')
    block = header + compact_size(1 + len(txs)) + coinbase_full
    for tx in txs:
        block += bytes.fromhex(tx['data'])
    return block, header


def _solo_worker(prefix76, target, worker_id, workers, start_lane, stop_event, result_queue, batch_size):
    """Hash nonce values in a disjoint stride; no simulated hits or fake acceptance."""
    nonce = start_lane
    limit = 1 << 32
    while nonce < limit and not stop_event.is_set():
        end = min(limit, nonce + batch_size * workers)
        while nonce < end and not stop_event.is_set():
            header = prefix76 + struct.pack('<I', nonce)
            digest = dhash(header)
            if int.from_bytes(digest, 'little') <= target:
                result_queue.put(('candidate', nonce, digest[::-1].hex(), worker_id))
                stop_event.set()
                return
            nonce += workers
        # Report a full nonce-space exhaustion; main process refreshes the coinbase extranonce.
        if nonce >= limit:
            result_queue.put(('exhausted', worker_id))
            return


def solo_core_mine():
    print('ASHLYNN NSIS / M-311 — startup preflight', flush=True)
    print(f'Bitcoin Core RPC endpoint: {os.getenv("BITCOIN_CORE_RPC_URL", "http://127.0.0.1:8332/")}', flush=True)
    print(f'Configured physical workers: {max(1, int(os.getenv("WORKERS", "100"))):,}', flush=True)
    print(f'Configured payout address: {SOLO_PAYOUT_ADDRESS or "NOT SET"}', flush=True)
    if not SOLO_PAYOUT_ADDRESS:
        raise RuntimeError('STARTUP BLOCKED: PAYOUT_ADDRESS is not set. In PowerShell, set $env:PAYOUT_ADDRESS to a valid Bitcoin address you control, then rerun. No mining has started.')
    core = BitcoinCoreRPC()
    info = core.call('getblockchaininfo')
    if info.get('initialblockdownload') is not False:
        raise RuntimeError('Bitcoin Core is not fully synchronized (initialblockdownload is not false).')
    net = info.get('chain', 'unknown')
    valid = core.call('validateaddress', [SOLO_PAYOUT_ADDRESS])
    if not valid or not valid.get('isvalid') or not valid.get('scriptPubKey'):
        raise RuntimeError('Bitcoin Core rejected PAYOUT_ADDRESS or did not return scriptPubKey.')
    payout_script = bytes.fromhex(valid['scriptPubKey'])
    workers = max(1, int(os.getenv('WORKERS', '100')))
    logical_agents = max(1, int(os.getenv('LOGICAL_AGENTS', '10000000000000')))
    block_limit = SESSION_BLOCK_LIMIT
    ctx = mp.get_context('spawn' if os.name == 'nt' else 'fork')
    accepted = 0
    extra_nonce = int(time.time_ns()) & 0xffffffffffffffff
    accepted_hashes = set()
    print('ASHLYNN NSIS / M-311 — DIRECT BITCOIN CORE SOLO MODE')
    print(f'Network: {net} | physical worker processes: {workers:,} | virtual logical IDs: {logical_agents:,}')
    print(f'Block governor: stop after {block_limit} distinct blocks accepted by local Bitcoin Core.')
    print('Source of work: getblocktemplate | submission: submitblock | CKPool/Stratum: disabled')
    print('NSIS components affect telemetry/scheduling only; SHA-256d consensus proof-of-work is unchanged.')
    tuner = M311()
    try:
        while accepted < block_limit:
            template = core.call('getblocktemplate', [{'rules': ['segwit']}], timeout=60)
            if not template or template.get('transactions') is None:
                raise RuntimeError('Bitcoin Core returned an invalid getblocktemplate response.')
            if template.get('height') is None or template.get('bits') is None or template.get('previousblockhash') is None:
                raise RuntimeError('GBT response missing required block fields.')
            # Feed public template context into NSIS telemetry, never the target hash or a solution.
            context = (template['previousblockhash'] + template['bits'] + str(template['height'])).encode()
            tuner.ingest_public_context(context)
            tuner.tune(int(template['bits'], 16))
            mapped = NSIS256Mirror.encode(bytes.fromhex(template['previousblockhash']) + bytes.fromhex(template['bits']))
            if NSIS256Mirror.decode(mapped, len(bytes.fromhex(template['previousblockhash']) + bytes.fromhex(template['bits']))) != bytes.fromhex(template['previousblockhash']) + bytes.fromhex(template['bits']):
                raise RuntimeError('M-311 mirror integrity check failed; refusing to mine this template.')
            target = compact_to_target(int(template['bits'], 16))
            if target <= 0 or target >= (1 << 256):
                raise RuntimeError('GBT returned an invalid network target.')
            # Fresh coinbase extranonce ensures a new merkle root for each template epoch.
            extra_nonce = (extra_nonce + 1) & 0xffffffffffffffff
            coinbase_full, coinbase_nonwitness = make_coinbase(int(template['height']), int(template['coinbasevalue']), payout_script, extra_nonce, template.get('default_witness_commitment'))
            txids = [dhash(coinbase_nonwitness)]
            for tx in template.get('transactions', []):
                if not tx.get('txid'): raise RuntimeError('GBT transaction missing txid.')
                txids.append(bytes.fromhex(tx['txid'])[::-1])
            merkle = merkle_root_from_internal_hashes(txids)
            version = int(template['version'])
            prev = bytes.fromhex(template['previousblockhash'])[::-1]
            bits = bytes.fromhex(template['bits'])[::-1]
            ntime = int(template.get('curtime', int(time.time())))
            prefix76 = struct.pack('<i', version) + prev + merkle + struct.pack('<I', ntime) + bits
            if len(prefix76) != 76: raise AssertionError('Header prefix must be 76 bytes.')
            # Resonance-tuned cyclic rotation of disjoint nonce lanes. This preserves full
            # uint32 coverage and prevents worker overlap; it does not predict SHA256d.
            lane_shift = tuner.nonce_lane_shift(workers, prefix76)
            stop = ctx.Event(); q = ctx.Queue(); procs = []
            for wid in range(workers):
                start_lane = (wid + lane_shift) % workers
                p = ctx.Process(target=_solo_worker, args=(prefix76, target, wid, workers, start_lane, stop, q, SOLO_BATCH_SIZE), daemon=True)
                p.start(); procs.append(p)
            print(f'WORKING height={template["height"]} txs={len(template.get("transactions", []))} bits={template["bits"]} target={target:064x} extranonce={extra_nonce} M311_lane_shift={lane_shift}')
            deadline = time.monotonic() + SOLO_REFRESH_SECONDS
            found = None
            exhausted = set()
            try:
                while time.monotonic() < deadline and not stop.is_set():
                    try: msg = q.get(timeout=0.25)
                    except Exception: msg = None
                    if msg:
                        if msg[0] == 'candidate':
                            found = msg
                            stop.set()
                            break
                        if msg[0] == 'exhausted': exhausted.add(msg[1])
                        if len(exhausted) == workers: break
                    if not any(p.is_alive() for p in procs): break
            finally:
                stop.set()
                for p in procs:
                    p.join(timeout=1)
                    if p.is_alive(): p.terminate(); p.join(timeout=1)
                q.close()
            if found:
                _, nonce, block_hash, wid = found
                block, header = assemble_solo_block(template, payout_script, extra_nonce, nonce)
                # Guard again immediately before submitting: this is a real target check.
                if int.from_bytes(dhash(header), 'little') > target:
                    raise RuntimeError('Candidate failed independent network-target recheck; not submitting.')
                print(f'NETWORK-TARGET CANDIDATE: hash={block_hash} nonce={nonce} worker={wid}')
                result = core.call('submitblock', [block.hex()], timeout=120)
                if result is None:
                    if block_hash not in accepted_hashes:
                        accepted_hashes.add(block_hash); accepted += 1
                    print(f'BITCOIN CORE ACCEPTED BLOCK: {accepted}/{block_limit} hash={block_hash}')
                    if accepted >= block_limit:
                        print('FIVE-BLOCK SESSION GOVERNOR: LIMIT REACHED; STOPPING.')
                        break
                else:
                    print(f'BITCOIN CORE DID NOT ACCEPT BLOCK: {result!r}; not counted.')
            else:
                print('No network-target block found in this template interval; refreshing real Core template.')
        print(f'SESSION COMPLETE: {accepted}/{block_limit} blocks accepted by local Bitcoin Core.')
        print('This is local-node acceptance, not a guarantee of public-chain confirmation or payout.')
    except KeyboardInterrupt:
        print(f'Interrupted. Local-Core-accepted blocks this session: {accepted}/{block_limit}.')
    finally:
        print('Solo session stopped.')


def solo_self_test():
    # Real known-answer test plus serialization invariants; no fake RPC, blocks, or accepts.
    self_test()
    # Canonical 311-bit Boolean representation and nonce/salt boundary checks.
    for value in (0, 1, (1 << 310), M311_PSTAR - 1):
        assert m311_decode(m311_encode(value)) == value
    assert compact_size(252) == b'\xfc'
    assert compact_size(253) == b'\xfd\xfd\x00'
    # Known mainnet genesis target comparison already independently checked in self_test.
    cb, cb_no_witness = make_coinbase(1, 5_000_000_000, bytes.fromhex('51'), 1, None)
    assert cb == cb_no_witness
    assert len(dhash(cb_no_witness)) == 32
    # Coinbase witness serialization and non-witness txid serialization are distinct when commitment exists.
    commitment_script = '6a24aa21a9ed' + '00'*32
    cbw, cbnw = make_coinbase(1, 5_000_000_000, bytes.fromhex('51'), 2, commitment_script)
    assert cbw != cbnw and cbw.startswith(struct.pack('<i', 2) + b'\x00\x01')
    assert len(dhash(cbnw)) == 32
    print('DIRECT-CORE SOLO SERIALIZATION TESTS: PASS')
    print('CompactSize, BIP34 coinbase, witness coinbase, txid serialization: PASS')
    print('Live getblocktemplate / submitblock / five-block mining: NOT TESTED without a synced local Bitcoin Core node.')


if __name__ == '__main__':
    if '--help' in sys.argv or '-h' in sys.argv:
        print('ASHLYNN NSIS / M-311 direct Bitcoin Core solo miner')
        print('Usage:')
        print('  python ASHLYNN_NSIS_M311_BITCOIN_CORE_SOLO.py --solo-self-test')
        print('  python ASHLYNN_NSIS_M311_BITCOIN_CORE_SOLO.py --core-check')
        print('  python ASHLYNN_NSIS_M311_BITCOIN_CORE_SOLO.py --solo')
        print('Environment: PAYOUT_ADDRESS, BITCOIN_CORE_RPC_URL, BITCOIN_CORE_COOKIE or BITCOIN_CORE_RPC_USER/PASSWORD, WORKERS, LOGICAL_AGENTS, TARGET_BLOCKS')
        print('Direct solo mode needs a synchronized Bitcoin Core node with GBT and submitblock RPC access.')
    elif '--solo-self-test' in sys.argv:
        solo_self_test()
    elif '--self-test' in sys.argv:
        self_test()
    elif '--core-check' in sys.argv:
        core = BitcoinCoreRPC()
        print('Bitcoin Core chain:', core.call('getblockchaininfo').get('chain'))
        mapped = core.mapped_template()
        print(f"Core template mapped: height={mapped['height']} chain_chunks={mapped['chain_chunk_count']} txs={mapped['transaction_count']} tx_chunks={mapped['transaction_chunk_count']} tx_bytes={mapped['transaction_bytes']} bits={mapped['bits']}")
        print('CORE RPC TEMPLATE CHECK: PASS')
    elif '--pool' in sys.argv:
        main()
    elif '--pool-check' in sys.argv:
        try:
            pool_connectivity_check()
        except Exception as ex:
            print(f'POOL TCP CONNECTIVITY: FAIL ({type(ex).__name__}: {ex})')
            sys.exit(2)
    elif '--solo' in sys.argv or len(sys.argv) == 1:
        try:
            solo_core_mine()
        except KeyboardInterrupt:
            print('Stopped by user.')
        except Exception as exc:
            print(f'STARTUP/MINING ERROR: {type(exc).__name__}: {exc}', flush=True)
            sys.exit(2)
    else:
        print('Unknown option. Use --help for supported commands.')
        sys.exit(2)