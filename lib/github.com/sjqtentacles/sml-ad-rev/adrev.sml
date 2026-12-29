structure AdRev :> ADREV =
struct
  type t = { scalar : real, deriv : int -> real }

  fun var (x : real) (id : int) : t = { scalar = x, deriv = fn j => if j = id then 1.0 else 0.0 }
  fun const (c : real) : t = { scalar = c, deriv = fn _ => 0.0 }
  fun value (t : t) : real = #scalar t
  fun grad (t : t) (id : int) : real = (#deriv t) id
  fun gradAll (t : t) (ids : int list) : real list = List.map (#deriv t) ids

  (* Local derivative times operand partial. A partial of zero means the operand
     does not depend on the variable, so the product is zero even when the local
     derivative is infinite (where IEEE gives inf * 0.0 = nan). *)
  fun times (g : real, d : real) : real = if Real.== (d, 0.0) then 0.0 else g * d

  fun add (tA : t) (tB : t) : t =
    let val {scalar=sa, deriv=da} = tA val {scalar=sb, deriv=db} = tB
    in { scalar = sa + sb, deriv = fn i => da i + db i } end

  fun sub (tA : t) (tB : t) : t =
    let val {scalar=sa, deriv=da} = tA val {scalar=sb, deriv=db} = tB
    in { scalar = sa - sb, deriv = fn i => da i - db i } end

  fun mul (tA : t) (tB : t) : t =
    let val {scalar=sa, deriv=da} = tA val {scalar=sb, deriv=db} = tB
    in { scalar = sa * sb, deriv = fn i => times (sb, da i) + times (sa, db i) } end

  fun neg (tA : t) : t =
    let val {scalar=sa, deriv=da} = tA
    in { scalar = ~sa, deriv = fn i => ~ (da i) } end

  (* d/dx (a / b) = (a' - (a / b) b') / b, a form that never squares b: b^2
     overflows or underflows long before the derivative does. *)
  fun divide (tA : t) (tB : t) : t =
    let val {scalar=sa, deriv=da} = tA val {scalar=sb, deriv=db} = tB
        val q = sa / sb
        fun over n = if Real.== (n, 0.0) then 0.0 else n / sb
    in { scalar = q, deriv = fn i => over (da i - times (q, db i)) } end

  (* d/dx (1 / a) = -(a' / a) / a, again without squaring a *)
  fun recip (tA : t) : t =
    let val {scalar=sa, deriv=da} = tA
    in { scalar = 1.0 / sa, 
         deriv = fn i =>
           let val d = da i
           in if Real.== (d, 0.0) then 0.0 else ~ (d / sa) / sa end } end

  fun scale (c : real) (tA : t) : t =
    let val {scalar=sa, deriv=da} = tA
    in { scalar = c * sa, deriv = fn i => c * (da i) } end

  fun addConst (c : real) (tA : t) : t =
    let val {scalar=sa, deriv=da} = tA
    in { scalar = c + sa, deriv = da } end

  (* For a unary g with value v = g(x) and local derivative g'(x), the chain
     rule gives (g . f)'(i) = g'(x) * f'(i). *)
  fun chain (v : real) (gprime : real) (tA : t) : t =
    let val {scalar=_, deriv=da} = tA
    in { scalar = v, deriv = fn i => times (gprime, da i) } end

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
