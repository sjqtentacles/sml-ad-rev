(* demo.sml - build a small autodiff expression f(x,y) = x^2 + sin(y), read
   off its value and gradient, then exercise the transcendental/power helpers
   directly. Deterministic: no wall-clock, no unseeded randomness. *)

fun fmt (r : real) : string =
  let val r = if Real.== (r, 0.0) then 0.0 else r
  in Real.fmt (StringCvt.FIX (SOME 6)) r end

val x = AdRev.var 3.0 1
val y = AdRev.var 2.0 2
val f = AdRev.add (AdRev.mul x x) (AdRev.sin y)   (* f = x^2 + sin(y) *)

val () = print "f(x,y) = x^2 + sin(y) at x=3.0, y=2.0:\n"
val () = print ("  value f     = " ^ fmt (AdRev.value f) ^ "\n")
val () = print ("  grad f 1    = " ^ fmt (AdRev.grad f 1) ^ "  (df/dx = 2x)\n")
val () = print ("  grad f 2    = " ^ fmt (AdRev.grad f 2) ^ "  (df/dy = cos(y))\n")
val () = print ("  gradAll f   = ["
                ^ String.concatWith ", " (List.map fmt (AdRev.gradAll f [1,2]))
                ^ "]\n")

val () = print "\nTranscendental / power helpers:\n"

val e1 = AdRev.exp (AdRev.const 1.0)
val () = print ("  exp(const 1.0)          = " ^ fmt (AdRev.value e1) ^ "\n")

val p = AdRev.pow x 3.0
val () = print ("  pow x 3.0 value         = " ^ fmt (AdRev.value p) ^ "\n")
val () = print ("  pow x 3.0 grad wrt id1  = " ^ fmt (AdRev.grad p 1)
                ^ "  (d/dx x^3 = 3x^2)\n")

val s1 = AdRev.sqrt (AdRev.const 4.0)
val () = print ("  sqrt(const 4.0)         = " ^ fmt (AdRev.value s1) ^ "\n")

val l1 = AdRev.log (AdRev.const 10.0)
val () = print ("  log(const 10.0)         = " ^ fmt (AdRev.value l1) ^ "\n")
