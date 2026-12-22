"""45-cell shot target matrix. DESIGN INTENT, written before any model output was computed.
Reference shooter: rating 70, balanced, stationary, fresh. Values are make %. PROPOSED, needs Owner approval (OD-19).
Principles: open good three ~1.44 pts/shot; open good mid ~1.24; long two is the worst open shot;
timing matters more than ratings; contest 0.8 roughly halves a good shot; nothing is guaranteed except near the rim."""
DIST=(1.5,4.6,6.0,6.9,8.0); TIM=('perfect','good','other'); CON=(0.0,0.4,0.8)
T={(0.0,'perfect'):(96,82,78,72,60),(0.0,'good'):(86,62,56,48,38),(0.0,'other'):(62,36,31,26,18),
   (0.4,'perfect'):(86,66,61,55,43),(0.4,'good'):(68,46,40,34,25),(0.4,'other'):(45,24,20,17,11),
   (0.8,'perfect'):(72,50,45,40,29),(0.8,'good'):(50,32,27,23,16),(0.8,'other'):(30,14,12,10,6)}
