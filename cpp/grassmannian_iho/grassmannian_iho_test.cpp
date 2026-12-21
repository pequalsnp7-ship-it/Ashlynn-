#include <array>
#include <cassert>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <vector>
#include <algorithm>

// Exact-integer Gr(2,4) / IHO bridge test.
// Pluecker slot order: p12,p13,p14,p23,p24,p34.
struct Plucker6 {
  std::int64_t p12, p13, p14, p23, p24, p34;
};

static Plucker6 encode_bit(bool b) {
  // Wedge of u=(1,0,0,b), v=(0,1,b,0), matching
  // M311.Geometry.AssignmentCodec.assignmentRow1/assignmentRow2.
  const std::int64_t x = b ? 1 : 0;
  return {1, x, 0, 0, -x, -x};
}

static bool klein(const Plucker6& p) {
  return p.p12*p.p34 - p.p13*p.p24 + p.p14*p.p23 == 0;
}

static bool decode_bit(const Plucker6& p) { return p.p13 == 1; }

using Assignment = std::array<bool,4>;
struct Lit { unsigned var; bool positive; };
using Clause = std::vector<Lit>;
using CNF = std::vector<Clause>;

static bool clause_ok(const Assignment& a, const Clause& c) {
  for (const auto& l : c) if (a.at(l.var) == l.positive) return true;
  return false;
}
static unsigned energy(const Assignment& a, const CNF& f) {
  unsigned e=0; for (const auto& c : f) if (!clause_ok(a,c)) ++e; return e;
}
static unsigned seb_correlation(const Assignment& a) {
  unsigned c=0;
  for (bool x : a) for (bool y : a) if (x==y) ++c;
  return c;
}
static unsigned lagrangian(const Assignment& a, const CNF& f) {
  // K=1,n=4: scale=21; diversity=0; complement=4.
  return energy(a,f)*21u + seb_correlation(a) + 4u;
}
static Assignment flip_mask(Assignment a, unsigned mask) {
  for (unsigned i=0;i<4;++i) if (mask & (1u<<i)) a[i]=!a[i];
  return a;
}

// Exact 21-clause formula from M311_Four_Variable_Global_Regression.lean.
static CNF regression_formula() {
  auto p=[](unsigned i){return Lit{i,true};};
  auto n=[](unsigned i){return Lit{i,false};};
  return {
    {p(0),n(1),p(3)}, {p(1),n(2),p(3)}, {p(0),p(1),p(2)},
    {p(0),n(2),n(3)}, {n(0),n(1),n(3)}, {p(0),n(1),n(3)},
    {n(1),p(2),n(3)}, {n(0),n(1),p(2)}, {p(0),p(1),p(3)},
    {p(0),p(1),n(3)}, {p(0),n(1),p(2)}, {n(0),p(1),p(3)},
    {p(0),n(1),n(2)}, {n(0),p(1),n(2)}, {n(0),p(2),p(3)},
    {p(0),p(2),p(3)}, {p(1),n(2),n(3)}, {n(0),n(2),n(3)},
    {n(0),n(1),p(3)}, {n(0),n(1),n(2)}, {n(1),p(2),p(3)}
  };
}

enum class Mode { Low, High };
struct IHOState {
  std::int64_t frequency_tick; // 1/10,000 units
  Mode mode;
  std::uint64_t cycle;
  std::int64_t iho_tick;
};
static IHOState iho_step(IHOState s) {
  if (s.mode==Mode::Low) {
    if (5888000 <= s.frequency_tick) s.mode=Mode::High;
  } else {
    if (s.frequency_tick < 5887500) s.mode=Mode::Low;
  }
  ++s.cycle;
  return s;
}

int main() {
  // Exhaust all one-bit frame values: exact round trip and Klein equation.
  for (unsigned b=0;b<2;++b) {
    const auto p=encode_bit(b!=0);
    assert(klein(p));
    assert(decode_bit(p)==(b!=0));
  }
  // Test every 4-bit assignment's four independent Grassmannian frames.
  for (unsigned mask=0;mask<16;++mask) {
    Assignment a{};
    for(unsigned i=0;i<4;++i) a[i]=(mask>>i)&1u;
    for(bool b:a) {
      const auto p=encode_bit(b);
      assert(klein(p));
      assert(decode_bit(p)==b);
    }
  }

  const CNF f=regression_formula();
  const Assignment initial{false,true,true,false}; // 0110
  const Assignment target{true,false,false,true};  // 1001
  assert(f.size()==21);
  assert(energy(initial,f)==2);
  assert(energy(target,f)==0);
  assert(lagrangian(initial,f)==54);
  assert(lagrangian(target,f)==12);
  for(unsigned mask=0;mask<15;++mask)
    assert(lagrangian(flip_mask(initial,mask),f)>=lagrangian(initial,f));
  assert(flip_mask(initial,15)==target);
  assert(lagrangian(flip_mask(initial,15),f)<lagrangian(initial,f));

  // Integer Channel-37 hysteresis and strict cycle progression.
  auto low=iho_step({5888000,Mode::Low,59,43500});
  assert(low.mode==Mode::High && low.cycle==60);
  auto held=iho_step({5887750,Mode::High,60,43500});
  assert(held.mode==Mode::High && held.cycle==61);
  auto released=iho_step({5887499,Mode::High,61,43500});
  assert(released.mode==Mode::Low && released.cycle==62);
  assert(low.iho_tick==43500 && low.frequency_tick==5888000);

  std::cout << "PASS: 4-bit Grassmannian frames, exact Klein checks, "
               "Boolean round-trip, 21-clause regression, four-coordinate "
               "transition, and integer IHO hysteresis.\\n";
}
