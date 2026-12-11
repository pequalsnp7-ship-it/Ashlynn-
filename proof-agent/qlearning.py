"""Tabular Q-learning policy for proof-action scheduling; policy scores are never proof evidence."""
import json,random,os
class ProofPolicy:
 def __init__(self,path="qtable.json",alpha=.15,gamma=.92,epsilon=.12,seed=311):
  self.path=path;self.alpha=alpha;self.gamma=gamma;self.epsilon=epsilon;self.r=random.Random(seed);self.q={}
  if os.path.exists(path):
   try:self.q=json.load(open(path))
   except (ValueError,OSError):self.q={}
 def key(self,state):return json.dumps(state,sort_keys=True,separators=(",",":"))
 def choose(self,state,actions):
  if not actions:raise ValueError("empty action set")
  k=self.key(state);row=self.q.setdefault(k,{})
  if self.r.random()<self.epsilon:return self.r.choice(actions)
  return max(actions,key=lambda a:row.get(a,0.0))
 def update(self,state,action,reward,next_state,next_actions,terminal=False):
  k=self.key(state);nk=self.key(next_state);row=self.q.setdefault(k,{})
  target=reward+(0 if terminal or not next_actions else self.gamma*max(self.q.setdefault(nk,{}).get(a,0.0) for a in next_actions))
  row[action]=row.get(action,0.0)+self.alpha*(target-row.get(action,0.0))
 def save(self):
  tmp=self.path+".tmp";json.dump(self.q,open(tmp,"w"),sort_keys=True);os.replace(tmp,self.path)
