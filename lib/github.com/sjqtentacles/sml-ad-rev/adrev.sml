structure AdRev :> ADREV =
struct
  (* `uses i` says whether the expression was built from variable i at all. A
     partial of 0.0 alone does not: x * x has one at x = 0. *)
  type t = { scalar : real, deriv : int -> real, uses : int -> bool }

  fun var (x : real) (id : int) : t =
    { scalar = x, deriv = fn j => if j = id then 1.0 else 0.0,
      uses = fn j => j = id }
  fun const (c : real) : t =
    { scalar = c, deriv = fn _ => 0.0, uses = fn _ => false }
  fun value (t : t) : real = #scalar t
  fun grad (t : t) (id : int) : real = (#deriv t) id
  fun gradAll (t : t) (ids : int list) : real list = List.map (#deriv t) ids

  fun either (tA : t, tB : t) = fn i => #uses tA i orelse #uses tB i

  (* f d, where f multiplies by a local derivative and d is t's partial for
     variable i. If t does not depend on i the result is zero even when the
     local derivative is infinite (where IEEE gives inf * 0.0 = nan). If it does
     depend on i, that nan is right: log (x * x) has no derivative at 0. *)
  fun through (t : t, i : int) (f : real -> real) : real =
    let
      val d = #deriv t i
      val r = f d
    in
      if Real.== (d, 0.0) andalso Real.isNan r andalso not (#uses t i)
      then 0.0 else r
    end

  fun add (tA : t) (tB : t) : t =
    let val {scalar=sa, deriv=da, ...} = tA val {scalar=sb, deriv=db, ...} = tB
    in { scalar = sa + sb, deriv = fn i => da i + db i, uses = either (tA, tB) } end

  fun sub (tA : t) (tB : t) : t =
    let val {scalar=sa, deriv=da, ...} = tA val {scalar=sb, deriv=db, ...} = tB
    in { scalar = sa - sb, deriv = fn i => da i - db i, uses = either (tA, tB) } end

  fun mul (tA : t) (tB : t) : t =
    let val sa = #scalar tA val sb = #scalar tB
    in { scalar = sa * sb,
         deriv = fn i => through (tA, i) (fn d => sb * d)
                         + through (tB, i) (fn d => sa * d),
         uses = either (tA, tB) } end

  fun neg (tA : t) : t =
    let val {scalar=sa, deriv=da, uses} = tA
    in { scalar = ~sa, deriv = fn i => ~ (da i), uses = uses } end

  (* d/dx (a / b) = (a' - (a / b) b') / b, a form that never squares b: b^2
     overflows or underflows long before the derivative does. *)
  fun divide (tA : t) (tB : t) : t =
    let val sa = #scalar tA val sb = #scalar tB
        val q = sa / sb
        val uses = either (tA, tB)
    in { scalar = q,
         deriv = fn i =>
           let val n = #deriv tA i - through (tB, i) (fn d => q * d)
           in if Real.== (n, 0.0) andalso not (uses i) then 0.0 else n / sb end,
         uses = uses } end

  (* d/dx (1 / a) = -(a' / a) / a, again without squaring a *)
  fun recip (tA : t) : t =
    let val sa = #scalar tA
    in { scalar = 1.0 / sa,
         deriv = fn i => through (tA, i) (fn d => ~ (d / sa) / sa),
         uses = #uses tA } end

  fun scale (c : real) (tA : t) : t =
    { scalar = c * #scalar tA,
      deriv = fn i => through (tA, i) (fn d => c * d), uses = #uses tA }

  fun addConst (c : real) (tA : t) : t =
    let val {scalar=sa, deriv=da, uses} = tA
    in { scalar = c + sa, deriv = da, uses = uses } end

  (* For a unary g with value v = g(x) and local derivative g'(x), the chain
     rule gives (g . f)'(i) = g'(x) * f'(i). *)
  fun chain (v : real) (gprime : real) (tA : t) : t =
    { scalar = v, deriv = fn i => through (tA, i) (fn d => gprime * d),
      uses = #uses tA }

  fun exp (tA : t) : t =
    let val sa = #scalar tA val e = Math.exp sa
    in chain e e tA end

  fun log (tA : t) : t =
    let val sa = #scalar tA
    in chain (Math.ln sa) (1.0 / sa) tA end

  fun sin (tA : t) : t =
    let val sa = #scalar tA
    in chain (Math.sin sa) (Math.cos sa) tA end

  fun cos (tA : t) : t =
    let val sa = #scalar tA
    in chain (Math.cos sa) (~ (Math.sin sa)) tA end

  fun tanh (tA : t) : t =
    let val sa = #scalar tA val th = Math.tanh sa
    in chain th (1.0 - th * th) tA end

  fun sqrt (tA : t) : t =
    let val sa = #scalar tA val r = Math.sqrt sa
    in chain r (0.5 / r) tA end

  (* d/dx (a^p) = p * a^(p-1) * a'; a^0 is the constant 1, also at a = 0 where
     a^(p-1) is infinite *)
  fun pow (tA : t) (p : real) : t =
    let val sa = #scalar tA
        val g = if Real.== (p, 0.0) then 0.0 else p * Math.pow (sa, p - 1.0)
    in chain (Math.pow (sa, p)) g tA end
end
