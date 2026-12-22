#include <array>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>
#include <boost/multiprecision/cpp_int.hpp>

// Exact IHO/Grassmannian reference component; Boost multiprecision is a build dependency. This is a bounded geometric
// state-transition module, not a general SAT solver or a universal proof.
using boost::multiprecision::cpp_int;
namespace m311 {
using V4=std::array<cpp_int,4>; using P6=std::array<cpp_int,6>;
using B8=std::array<bool,8>;
using Assignment=std::vector<bool>;
// Lossless per-coordinate Grassmannian frame, matching
// M311.Geometry.AssignmentCodec.encodeBit over exact integers.
struct BitFrame { std::array<cpp_int,6> p; };
BitFrame encode_bit(bool b){
 const cpp_int x=b?1:0;
 return BitFrame{{1,x,0,0,-x,-x}};
}
bool bit_frame_klein(const BitFrame& f){
 return f.p[0]*f.p[5]-f.p[1]*f.p[4]+f.p[2]*f.p[3]==0;
}
bool canonical_bit_frame(const BitFrame& f){
 if(f.p[1]!=0 && f.p[1]!=1)return false;
 const cpp_int x=f.p[1];
 return f.p[0]==1&&f.p[2]==0&&f.p[3]==0&&f.p[4]==-x&&f.p[5]==-x;
}
bool decode_bit(const BitFrame& f){
 if(!canonical_bit_frame(f)||!bit_frame_klein(f))
  throw std::invalid_argument("non-canonical Boolean Plucker frame");
 return f.p[1]==1;
}
std::vector<BitFrame> encode_assignment(const Assignment& a){
 std::vector<BitFrame> out;out.reserve(a.size());
 for(bool b:a){out.push_back(encode_bit(b));}
 return out;
}
Assignment decode_assignment(const std::vector<BitFrame>& frames){
 Assignment out;out.reserve(frames.size());
 for(const auto& f:frames){
  if(!bit_frame_klein(f))throw std::invalid_argument("frame outside Klein quadric");
  out.push_back(decode_bit(f));
 }
 return out;
}
const cpp_int Pstar=(cpp_int(1)<<311)-45;
constexpr std::int64_t scale=10000, sig=8935, cross=5888000, release=5887500;
constexpr std::int64_t ihoLo=42000, ihoHi=45000;
cpp_int modp(const cpp_int& x){cpp_int r=x%Pstar; return r<0?r+Pstar:r;}
P6 wedge(const V4&u,const V4&v){
 return {modp(u[0]*v[1]-u[1]*v[0]),modp(u[0]*v[2]-u[2]*v[0]),
 modp(u[0]*v[3]-u[3]*v[0]),modp(u[1]*v[2]-u[2]*v[1]),
 modp(u[1]*v[3]-u[3]*v[1]),modp(u[2]*v[3]-u[3]*v[2])};
}
bool klein(const P6&p){return modp(p[0]*p[5]-p[1]*p[4]+p[2]*p[3])==0;}
P6 project(const B8&a){V4 u{},v{};for(int i=0;i<4;++i){u[i]=a[i]?1:0;v[i]=a[i+4]?1:0;}return wedge(u,v);}
struct State{std::int64_t frequency;bool high;std::uint64_t cycle;std::int64_t iho;std::int64_t signature;};
State step(const State& s); // defined below after calibration guards
bool signature_ok(const State& s);
struct ScalableState { Assignment assignment; std::vector<BitFrame> frames; State controller; };
bool scalable_invariant(const ScalableState& s);
bool calibrated(const State&s){return s.frequency>=144000&&s.iho>=ihoLo&&s.iho<=ihoHi;}
ScalableState make_scalable_state(const Assignment& a,const State& controller){
 return ScalableState{a,encode_assignment(a),controller};
}
ScalableState apply_resonance_direction(const ScalableState& s,const Assignment& direction){
 if(!scalable_invariant(s))throw std::invalid_argument("invalid M-311 scalable state");
 if(direction.size()!=s.assignment.size())throw std::invalid_argument("direction dimension mismatch");
 Assignment next=s.assignment;
 for(std::size_t i=0;i<next.size();++i){if(direction[i])next[i]=!next[i];}
 return ScalableState{next,encode_assignment(next),step(s.controller)};
}
bool scalable_invariant(const ScalableState& s){
 if(s.frames.size()!=s.assignment.size()||!calibrated(s.controller)||!signature_ok(s.controller))return false;
 try{return decode_assignment(s.frames)==s.assignment;}catch(const std::exception&){return false;}
}
bool signature_ok(const State&s){return s.signature==sig&&sig*2000==1787*scale;}
// Compact architecture verifier: calibrated IHO state, exact 1787/2000
// signature, and a decomposable Grassmannian bivector on the Klein quadric.
bool alignment_verifier(const State&s,const P6&p){
 return calibrated(s)&&signature_ok(s)&&klein(p);
}
State step(const State&s){
 if(!calibrated(s))throw std::invalid_argument("outside calibrated IHO region");
 if(s.cycle==std::numeric_limits<std::uint64_t>::max())throw std::overflow_error("cycle overflow");
 State t=s;
 if(!t.high&&t.frequency>=cross){t.high=true;}
 else if(t.high&&t.frequency<=release){t.high=false;}
 ++t.cycle;
 return t;
}
void check(bool b,const char*m){if(!b)throw std::runtime_error(m);}
void self_test(){
 for(bool b : {false,true}){
  const auto frame=encode_bit(b);
  check(bit_frame_klein(frame),"lossless per-bit Klein frame");
  check(decode_bit(frame)==b,"lossless p13 Boolean round-trip");
 }
 const Assignment scalable{true,false,true,true,false,false,true,false,true};
 check(decode_assignment(encode_assignment(scalable))==scalable,
       "input-scalable lossless assignment round-trip");
 for(std::size_t n=0;n<=64;++n){
  Assignment sample(n);
  for(std::size_t i=0;i<n;++i)sample[i]=((17*i+13*n)%7)<3;
  const auto frames=encode_assignment(sample);
  check(decode_assignment(frames)==sample,"bounded-width assignment round-trip");
  for(const auto& frame:frames)
   check(canonical_bit_frame(frame)&&bit_frame_klein(frame),
         "canonical per-bit Klein frame");
 }
 auto malformed=encode_bit(true);malformed.p[3]=1;
 bool malformedRejected=false;
 try{(void)decode_bit(malformed);}catch(const std::invalid_argument&){malformedRejected=true;}
 check(malformedRejected,"reject non-canonical frame");
 const State initialController{cross,false,70,44000,sig};
 const auto scalableState=make_scalable_state(scalable,initialController);
 const Assignment alignedDirection{false,true,false,false,true,false,false,true,true};
 const auto advanced=apply_resonance_direction(scalableState,alignedDirection);
 check(scalable_invariant(advanced),"scalable coupled state invariant");
 check(advanced.controller.cycle==71,"scalable coupled cycle progress");
 check(advanced.frames.size()==scalable.size(),"one frame per Boolean coordinate");
 const auto badSignature=make_scalable_state(
  scalable,State{cross,false,72,44000,0});
 check(!scalable_invariant(badSignature),"reject invalid verifier signature");
 bool invalidStateRejected=false;
 try{(void)apply_resonance_direction(badSignature,alignedDirection);}
 catch(const std::invalid_argument&){invalidStateRejected=true;}
 check(invalidStateRejected,"do not advance invalid scalable state");
 const std::array<B8,4> samples{{
 B8{0,0,0,0,0,0,0,0},B8{1,0,0,0,0,1,0,0},
 B8{1,0,1,0,0,1,0,1},B8{1,1,1,1,1,1,1,1}}};
 for(const auto&a:samples)check(klein(project(a)),"Klein relation");
 State s{cross,false,59,44000,sig};auto t=step(s);
 check(t.high&&t.cycle==60&&signature_ok(t),"crossing/signature/cycle");
 check(alignment_verifier(t,project(B8{1,0,1,0,0,1,0,1})),"combined alignment verifier");
 check(!step(State{release,true,60,ihoLo,sig}).high,"inclusive release boundary");
 check(step(State{release+1,true,61,ihoHi,sig}).high,"hysteresis hold above release");
 bool rejected=false;try{(void)step(State{144000,false,0,ihoLo-1,sig});}
 catch(const std::invalid_argument&){rejected=true;}check(rejected,"IHO band guard");
 rejected=false;try{(void)step(State{144000,false,std::numeric_limits<std::uint64_t>::max(),44000,sig});}
 catch(const std::overflow_error&){rejected=true;}check(rejected,"cycle overflow guard");
}
}
int main(int argc,char**argv){try{
 if(argc==2&&std::string(argv[1])=="--self-test"){m311::self_test();std::cout<<"PASS: lossless per-bit Grassmannian codec, Plucker/Klein, IHO band, Channel 37 hysteresis, cycle overflow, 1787/2000 signature\n";return 0;}
 m311::B8 a{1,0,1,0,0,1,0,1};auto p=m311::project(a);
 m311::State s{m311::cross,false,59,44000,m311::sig};auto t=m311::step(s);
 std::cout<<"P_star_bits="<<boost::multiprecision::msb(m311::Pstar)+1<<"\n"
 <<"klein_exact="<<(m311::klein(p)?"true":"false")<<"\n"
 <<"verifier_signature="<<(m311::signature_ok(s)?"true":"false")<<"\n"
 <<"alignment_verifier="<<(m311::alignment_verifier(s,p)?"true":"false")<<"\n"
 <<"channel37_high="<<(t.high?"true":"false")<<"\ncycle="<<t.cycle<<"\n";return 0;
 }catch(const std::exception&e){std::cerr<<e.what()<<"\n";return 1;}}
