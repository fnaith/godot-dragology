class_name COBYLAOptimizer
extends RefCounted

# Powell's COBYLA (Constrained Optimization BY Linear Approximations) port.
# Based on JSXGraph/jcobyla (Anders Gustafsson, Reinhard Oldenburg, Alfred Wassermann, Andreas Walter)
# which is a JS port of Powell's Fortran COBYLA.
#
# Public API kept compatible with existing DistanceMinimizer/VaryOp usage.

var rho_begin: float = 0.5
var rho_end: float = 1e-6
var max_iterations: int = 2000
var good_enough: float = -1.0  # if >=0, stop when objective (distance^2) <= this and constraints satisfied

const STATUS_NORMAL = 0
const STATUS_MAX_ITER = 1
const STATUS_ROUNDING_ERRORS = 2

var _nfvals: int = 0

func optimize(p_x0: PackedFloat64Array, p_objective: Callable, p_constraints: Array = [], p_bounds: Array = []) -> Dictionary:
	var n = p_x0.size()
	# Flatten constraints into a list of callables, each returning float, <=0 satisfied
	var constraint_fns: Array = []
	for c in p_constraints:
		if c is Callable:
			constraint_fns.append(c)
	# Bounds as inequality constraints: lo-x <= 0, x-hi <= 0
	var bound_fns: Array = []
	for i in range(min(n, p_bounds.size())):
		var b = p_bounds[i]
		if b is Array and b.size() >= 2:
			var lo = float(b[0])
			var hi = float(b[1])
			var idx = i
			bound_fns.append(func(x: PackedFloat64Array) -> float: return lo - x[idx])
			bound_fns.append(func(x: PackedFloat64Array) -> float: return x[idx] - hi)
	var all_constraints: Array = constraint_fns + bound_fns
	var m = _count_constraints(all_constraints, p_x0)

	var x = PackedFloat64Array()
	x.resize(n)
	for i in range(n):
		x[i] = p_x0[i]

	_nfvals = 0
	var maxfun = max_iterations
	if maxfun <= 0:
		maxfun = 2000

	# calcfc: n, m, x (0-based PackedFloat64Array), con (1-based array, con[k]>=0 satisfied) -> f
	var calcfc = func(nn: int, mm: int, xv: PackedFloat64Array, con: PackedFloat64Array) -> float:
		_nfvals += 1
		var f = float(p_objective.call(xv))
		var k = 1
		for cf in all_constraints:
			var v = cf.call(xv)
			if v is Array:
				for vi in v:
					# our convention: <=0 satisfied. COBYLA wants con>=0 satisfied.
					con[k] = -float(vi)
					k += 1
			else:
				con[k] = -float(v)
				k += 1
		# good_enough early exit: mark by storing in a special way? We'll check outside via wrapper state.
		return f

	# Wrap for good_enough: COBYLA doesn't natively support it. We check in calcfc by tracking best.
	var best_f = INF
	var best_feasible = false
	var stopped_early = false
	var calcfc_wrap = func(nn: int, mm: int, xv: PackedFloat64Array, con: PackedFloat64Array) -> float:
		var f = calcfc.call(nn, mm, xv, con)
		var resmax = 0.0
		for k in range(1, mm + 1):
			resmax = maxf(resmax, -con[k])
		var feasible = resmax <= 1e-6
		if feasible and f < best_f:
			best_f = f
			best_feasible = true
		if good_enough >= 0.0 and feasible and f <= good_enough:
			stopped_early = true
		return f

	var status = _find_minimum(calcfc_wrap, n, m, x, rho_begin, rho_end, 0, maxfun)

	var best_x = x.duplicate()
	var best_obj = float(p_objective.call(best_x))
	return {
		"x": best_x,
		"f": best_obj,
		"iterations": _nfvals,
		"converged": status == STATUS_NORMAL or stopped_early,
		"status": status,
		"stopped_early": stopped_early,
	}

func _count_constraints(all_constraints: Array, x0: PackedFloat64Array) -> int:
	var total = 0
	for cf in all_constraints:
		var v = cf.call(x0)
		if v is Array:
			total += v.size()
		else:
			total += 1
	return total

func _arr(n: int) -> PackedFloat64Array:
	var a = PackedFloat64Array()
	a.resize(n)
	for i in range(n):
		a[i] = 0.0
	return a

func _arr2(n: int, m: int) -> Array:
	var a = []
	a.resize(n)
	for i in range(n):
		var row = PackedFloat64Array()
		row.resize(m)
		for j in range(m):
			row[j] = 0.0
		a[i] = row
	return a

func _dot_row_col(lhs, row: int, rhs, col: int, start: int, end: int) -> float:
	var s = 0.0
	if row == -1:
		for i in range(start, end + 1):
			s += lhs[i] * rhs[i][col]
	else:
		if col == -1:
			for i in range(start, end + 1):
				s += lhs[row][i] * rhs[i]
		else:
			for i in range(start, end + 1):
				s += lhs[row][i] * rhs[i][col]
	return s

func _dot_col_col(mat1: Array, col1: int, mat2: Array, col2: int, start: int, end: int) -> float:
	var s = 0.0
	for i in range(start, end + 1):
		s += mat1[i][col1] * mat2[i][col2]
	return s

func _find_minimum(calcfc: Callable, n: int, m: int, x: PackedFloat64Array, rhobeg: float, rhoend: float, iprint: int, maxfun: int) -> int:
	var mpp = m + 2
	var iox = _arr(n + 1)
	for i in range(n):
		iox[i + 1] = x[i]
	var fcalcfc = func(nn: int, mm: int, thisx: PackedFloat64Array, con: PackedFloat64Array) -> float:
		var ix = PackedFloat64Array()
		ix.resize(nn)
		for i2 in range(nn):
			ix[i2] = thisx[i2 + 1]
		var ocon = _arr(mm + 1)
		var f = float(calcfc.call(nn, mm, ix, ocon))
		for i2 in range(mm):
			con[i2 + 1] = ocon[i2 + 1]
		return f
	var status = _cobylb(fcalcfc, n, m, mpp, iox, rhobeg, rhoend, iprint, maxfun)
	for i in range(n):
		x[i] = iox[i + 1]
	return status


func _trstlp(n: int, m: int, a: Array, b: PackedFloat64Array, rho: float, dx: PackedFloat64Array) -> bool:
	var nactx = 0
	var resold = 0.0
	var z = _arr2(1 + n, 1 + n)
	var zdota = _arr(2 + m)
	var vmultc = _arr(2 + m)
	var sdirn = _arr(1 + n)
	var dxnew = _arr(1 + n)
	var vmultd = _arr(2 + m)
	var iact = []
	iact.resize(2 + m)
	for _i in range(iact.size()):
		iact[_i] = 0
	var mcon = m
	var nact = 0
	for i in range(1, n + 1):
		z[i][i] = 1.0
		dx[i] = 0.0
	var icon = 0
	var resmax = 0.0
	if m >= 1:
		for k in range(1, m + 1):
			if b[k] > resmax:
				resmax = b[k]
				icon = k
		for k in range(1, m + 1):
			iact[k] = k
			vmultc[k] = resmax - b[k]
	var first = true
	while true:
		# L60
		if not first or (first and resmax == 0.0):
			mcon = m + 1
			icon = mcon
			iact[mcon] = mcon
			vmultc[mcon] = 0.0
		first = false
		var optold = 0.0
		var icount = 0
		var step = 0.0
		var stpful = 0.0
		var break_l60 = false
		while true:
			# L70
			var optnew = resmax if mcon == m else -_dot_row_col(dx, -1, a, mcon, 1, n)
			if icount == 0 or optnew < optold:
				optold = optnew
				nactx = nact
				icount = 3
			elif nact > nactx:
				nactx = nact
				icount = 3
			else:
				icount -= 1
			if icount == 0:
				break_l60 = true
				break
			if icon <= nact:
				if icon < nact:
					var isave = iact[icon]
					var vsave = vmultc[icon]
					var k = icon
					while k < nact:
						var kp = k + 1
						var kk = iact[kp]
						var sp = _dot_col_col(z, k, a, kk, 1, n)
						var ttemp = sqrt(sp * sp + zdota[kp] * zdota[kp])
						var alpha = zdota[kp] / ttemp if ttemp != 0.0 else 0.0
						var beta2 = sp / ttemp if ttemp != 0.0 else 0.0
						zdota[kp] = alpha * zdota[k]
						zdota[k] = ttemp
						for i in range(1, n + 1):
							var tv = alpha * z[i][kp] + beta2 * z[i][k]
							z[i][kp] = alpha * z[i][k] - beta2 * z[i][kp]
							z[i][k] = tv
						iact[k] = kk
						vmultc[k] = vmultc[kp]
						k = kp
					iact[k] = isave
					vmultc[k] = vsave
				nact -= 1
				if mcon > m:
					var ttemp2 = 1.0 / zdota[nact] if zdota[nact] != 0.0 else 0.0
					for k in range(1, n + 1):
						sdirn[k] = ttemp2 * z[k][nact]
				else:
					var ttemp3 = _dot_row_col(sdirn, -1, z, nact + 1, 1, n)
					for k in range(1, n + 1):
						sdirn[k] -= ttemp3 * z[k][nact + 1]
			else:
				var kk2 = iact[icon]
				for k in range(1, n + 1):
					dxnew[k] = a[k][kk2]
				var tot = 0.0
				var k2 = n
				while k2 > nact:
					var sp2 = 0.0
					var spabs = 0.0
					for i in range(1, n + 1):
						var tv2 = z[i][k2] * dxnew[i]
						sp2 += tv2
						spabs += absf(tv2)
					var acca = spabs + 0.1 * absf(sp2)
					var accb = spabs + 0.2 * absf(sp2)
					if spabs >= acca or acca >= accb:
						sp2 = 0.0
					if tot == 0.0:
						tot = sp2
					else:
						var kp2 = k2 + 1
						var ttemp4 = sqrt(sp2 * sp2 + tot * tot)
						var alpha2 = sp2 / ttemp4 if ttemp4 != 0.0 else 0.0
						var beta3 = tot / ttemp4 if ttemp4 != 0.0 else 0.0
						tot = ttemp4
						for i in range(1, n + 1):
							var tv3 = alpha2 * z[i][k2] + beta3 * z[i][kp2]
							z[i][kp2] = alpha2 * z[i][kp2] - beta3 * z[i][k2]
							z[i][k2] = tv3
					k2 -= 1
				if tot == 0.0:
					var ratio = -1.0
					var k3 = nact
					while k3 > 0:
						var zdotv = 0.0
						var zdvabs = 0.0
						for i in range(1, n + 1):
							var tv4 = z[i][k3] * dxnew[i]
							zdotv += tv4
							zdvabs += absf(tv4)
						var acca2 = zdvabs + 0.1 * absf(zdotv)
						var accb2 = zdvabs + 0.2 * absf(zdotv)
						if zdvabs < acca2 and acca2 < accb2:
							var ttemp5 = zdotv / zdota[k3] if zdota[k3] != 0.0 else 0.0
							if ttemp5 > 0.0 and iact[k3] <= m:
								var tempa2 = vmultc[k3] / ttemp5 if ttemp5 != 0.0 else INF
								if ratio < 0.0 or tempa2 < ratio:
									ratio = tempa2
							if k3 >= 2:
								var kw = iact[k3]
								for i in range(1, n + 1):
									dxnew[i] -= ttemp5 * a[i][kw]
							vmultd[k3] = ttemp5
						else:
							vmultd[k3] = 0.0
						k3 -= 1
					if ratio < 0.0:
						break_l60 = true
						break
					for k4 in range(1, nact + 1):
						vmultc[k4] = maxf(0.0, vmultc[k4] - ratio * vmultd[k4])
					if icon < nact:
						var isave2 = iact[icon]
						var vsave2 = vmultc[icon]
						var k5 = icon
						while k5 < nact:
							var kp3 = k5 + 1
							var kw2 = iact[kp3]
							var sp3 = _dot_col_col(z, k5, a, kw2, 1, n)
							var ttemp6 = sqrt(sp3 * sp3 + zdota[kp3] * zdota[kp3])
							var alpha3 = zdota[kp3] / ttemp6 if ttemp6 != 0.0 else 0.0
							var beta4 = sp3 / ttemp6 if ttemp6 != 0.0 else 0.0
							zdota[kp3] = alpha3 * zdota[k5]
							zdota[k5] = ttemp6
							for i in range(1, n + 1):
								var tv5 = alpha3 * z[i][kp3] + beta4 * z[i][k5]
								z[i][kp3] = alpha3 * z[i][k5] - beta4 * z[i][kp3]
								z[i][k5] = tv5
							iact[k5] = kw2
							vmultc[k5] = vmultc[kp3]
							k5 = kp3
						iact[k5] = isave2
						vmultc[k5] = vsave2
					var ttemp7 = _dot_col_col(z, nact, a, kk2, 1, n)
					if ttemp7 == 0.0:
						break_l60 = true
						break
					zdota[nact] = ttemp7
					vmultc[icon] = 0.0
					vmultc[nact] = ratio
				else:
					nact += 1
					zdota[nact] = tot
					vmultc[icon] = vmultc[nact]
					vmultc[nact] = 0.0
				iact[icon] = iact[nact]
				iact[nact] = kk2
				if mcon > m and kk2 != mcon:
					var k6 = nact - 1
					var sp4 = _dot_col_col(z, k6, a, kk2, 1, n)
					var ttemp8 = sqrt(sp4 * sp4 + zdota[nact] * zdota[nact])
					var alpha4 = zdota[nact] / ttemp8 if ttemp8 != 0.0 else 0.0
					var beta5 = sp4 / ttemp8 if ttemp8 != 0.0 else 0.0
					zdota[nact] = alpha4 * zdota[k6]
					zdota[k6] = ttemp8
					for i in range(1, n + 1):
						var tv6 = alpha4 * z[i][nact] + beta5 * z[i][k6]
						z[i][nact] = alpha4 * z[i][k6] - beta5 * z[i][nact]
						z[i][k6] = tv6
					iact[nact] = iact[k6]
					iact[k6] = kk2
					var tvmc = vmultc[k6]
					vmultc[k6] = vmultc[nact]
					vmultc[nact] = tvmc
				if mcon > m:
					var ttemp9 = 1.0 / zdota[nact] if zdota[nact] != 0.0 else 0.0
					for k in range(1, n + 1):
						sdirn[k] = ttemp9 * z[k][nact]
				else:
					var ttemp10 = (_dot_row_col(sdirn, -1, a, kk2, 1, n) - 1.0) / zdota[nact] if zdota[nact] != 0.0 else 0.0
					for k in range(1, n + 1):
						sdirn[k] -= ttemp10 * z[k][nact]
			# step to boundary of trust region
			var dd = rho * rho
			var sd = 0.0
			var ss = 0.0
			for i in range(1, n + 1):
				if absf(dx[i]) >= 1.0e-6 * rho:
					dd -= dx[i] * dx[i]
				sd += dx[i] * sdirn[i]
				ss += sdirn[i] * sdirn[i]
			if dd <= 0.0:
				break_l60 = true
				break
			var ttemp11 = sqrt(ss * dd)
			if absf(sd) >= 1.0e-6 * ttemp11:
				ttemp11 = sqrt(ss * dd + sd * sd)
			stpful = dd / (ttemp11 + sd) if (ttemp11 + sd) != 0.0 else 0.0
			step = stpful
			if mcon == m:
				var acca3 = step + 0.1 * resmax
				var accb3 = step + 0.2 * resmax
				if step >= acca3 or acca3 >= accb3:
					icon = 0
					break # break L70 icon>0 loop -> step check
				step = minf(step, resmax)
			for k in range(1, n + 1):
				dxnew[k] = dx[k] + step * sdirn[k]
			if mcon == m:
				resold = resmax
				resmax = 0.0
				for k in range(1, nact + 1):
					var kk3 = iact[k]
					var ttemp12 = b[kk3] - _dot_row_col(dxnew, -1, a, kk3, 1, n)
					resmax = maxf(resmax, ttemp12)
			# new Lagrange multipliers
			var k7 = nact
			while k7 >= 1:
				var zdotw = 0.0
				var zdwabs = 0.0
				for i in range(1, n + 1):
					var tv7 = z[i][k7] * dxnew[i]
					zdotw += tv7
					zdwabs += absf(tv7)
				var acca4 = zdwabs + 0.1 * absf(zdotw)
				var accb4 = zdwabs + 0.2 * absf(zdotw)
				if zdwabs >= acca4 or acca4 >= accb4:
					zdotw = 0.0
				vmultd[k7] = zdotw / zdota[k7] if zdota[k7] != 0.0 else 0.0
				if k7 >= 2:
					var kk4 = iact[k7]
					for i in range(1, n + 1):
						dxnew[i] -= vmultd[k7] * a[i][kk4]
				k7 -= 1
			if mcon > m:
				vmultd[nact] = maxf(0.0, vmultd[nact])
			for k in range(1, n + 1):
				dxnew[k] = dx[k] + step * sdirn[k]
			if mcon > nact:
				var kl = nact + 1
				for k in range(kl, mcon + 1):
					var kk5 = iact[k]
					var total3 = resmax - b[kk5]
					var sumabs = resmax + absf(b[kk5])
					for i in range(1, n + 1):
						var tv8 = a[i][kk5] * dxnew[i]
						total3 += tv8
						sumabs += absf(tv8)
					var acca5 = sumabs + 0.1 * absf(total3)
					var accb5 = sumabs + 0.2 * absf(total3)
					if sumabs >= acca5 or acca5 >= accb5:
						total3 = 0.0
					vmultd[k] = total3
			# fraction of step
			var ratio = 1.0
			icon = 0
			for k in range(1, mcon + 1):
				if vmultd[k] < 0.0:
					var denom = vmultc[k] - vmultd[k]
					var ttemp13 = vmultc[k] / denom if denom != 0.0 else 0.0
					if ttemp13 < ratio:
						ratio = ttemp13
						icon = k
			var ttemp14 = 1.0 - ratio
			for k in range(1, n + 1):
				dx[k] = ttemp14 * dx[k] + ratio * dxnew[k]
			for k in range(1, mcon + 1):
				vmultc[k] = maxf(0.0, ttemp14 * vmultc[k] + ratio * vmultd[k])
			if mcon == m:
				resmax = resold + ratio * (resmax - resold)
			if icon > 0:
				continue # L70
			if step == stpful:
				return true
			break # L70 endless -> loop L60
		if break_l60:
			if mcon == m:
				continue  # break L60 -> outer loop continues while mcon==m
			else:
				break  # break L60 -> outer exits, return false
		# break L70 icon>0 loop (icon==0) -> step==stpful check
		if step == stpful:
			return true
		# else continue L60/L70 endless
	if mcon == m:
		return false
	return false

func _cobylb(calcfc: Callable, n: int, m: int, mpp: int, x: PackedFloat64Array, rhobeg: float, rhoend: float, iprint: int, maxfun: int) -> int:
	var alpha = 0.25
	var beta = 2.1
	var gamma = 0.5
	var delta = 1.1
	var f = 0.0
	var resmax = 0.0
	var np = n + 1
	var mp = m + 1
	var rho = rhobeg
	var parmu = 0.0
	var iflag = false
	var ifull = false
	var parsig = 0.0
	var prerem = 0.0
	var prerec = 0.0
	var con = _arr(1 + mpp)
	var sim = _arr2(1 + n, 1 + np)
	var simi = _arr2(1 + n, 1 + n)
	var datmat = _arr2(1 + mpp, 1 + np)
	var a = _arr2(1 + n, 1 + mp)
	var vsig = _arr(1 + n)
	var veta = _arr(1 + n)
	var sigbar = _arr(1 + n)
	var dx = _arr(1 + n)
	var w = _arr(1 + n)
	var status = -1
	var nfvals = 0
	var temp = 1.0 / rho if rho != 0.0 else 0.0
	for i in range(1, n + 1):
		sim[i][np] = x[i]
		sim[i][i] = rho
		simi[i][i] = temp
	var jdrop = np
	var ibrnch = false

	var l40_break = false
	while not l40_break:
		# L40
		if nfvals >= maxfun and nfvals > 0:
			status = STATUS_MAX_ITER
			break
		nfvals += 1
		f = float(calcfc.call(n, m, x, con))
		resmax = 0.0
		for k in range(1, m + 1):
			resmax = maxf(resmax, -con[k])
		con[mp] = f
		con[mpp] = resmax
		if good_enough >= 0.0 and resmax <= 1e-6 and f <= good_enough:
			for k in range(1, n + 1):
				sim[k][np] = x[k]
			for i in range(1, mpp + 1):
				datmat[i][np] = con[i]
			status = STATUS_NORMAL
			break

		var skip_vertex_ident = true
		if not ibrnch:
			skip_vertex_ident = false
			for i in range(1, mpp + 1):
				datmat[i][jdrop] = con[i]
			if nfvals <= np:
				if jdrop <= n:
					if datmat[mp][np] <= f:
						x[jdrop] = sim[jdrop][np]
					else:
						sim[jdrop][np] = x[jdrop]
						for k in range(1, mpp + 1):
							datmat[k][jdrop] = datmat[k][np]
							datmat[k][np] = con[k]
						for k in range(1, jdrop + 1):
							sim[jdrop][k] = -rho
							var tmp2 = 0.0
							for i2 in range(k, jdrop + 1):
								tmp2 -= simi[i2][k]
							simi[jdrop][k] = tmp2
				if nfvals <= n:
					jdrop = nfvals
					x[jdrop] += rho
					continue # L40
			ibrnch = true

		var l140_continue = true
		while l140_continue:
			l140_continue = false
			var l40_cont = false
			var l140_cont = false
			var skip_accept = false
			var l550_iter = true
			while l550_iter:
				l550_iter = false # L550 is do-while(!endless) -> executes once unless continued
				if not skip_vertex_ident:
					# Identify optimal vertex
					var phimin = datmat[mp][np] + parmu * datmat[mpp][np]
					var nbest = np
					for j in range(1, n + 1):
						var tphi = datmat[mp][j] + parmu * datmat[mpp][j]
						if tphi < phimin:
							nbest = j
							phimin = tphi
						elif tphi == phimin and parmu == 0.0 and datmat[mpp][j] < datmat[mpp][nbest]:
							nbest = j
					if nbest <= n:
						for i in range(1, mpp + 1):
							var tmpv = datmat[i][np]
							datmat[i][np] = datmat[i][nbest]
							datmat[i][nbest] = tmpv
						for i in range(1, n + 1):
							var tmpv2 = sim[i][nbest]
							sim[i][nbest] = 0.0
							sim[i][np] += tmpv2
							var tempa = 0.0
							for k in range(1, n + 1):
								sim[i][k] -= tmpv2
								tempa -= simi[k][i]
							simi[nbest][i] = tempa
					# rounding error check disabled (testForRoundingErrors=false in upstream usage)
					# linear approximations
					for k in range(1, mp + 1):
						con[k] = -datmat[k][np]
						for j in range(1, n + 1):
							w[j] = datmat[k][j] + con[k]
						for i in range(1, n + 1):
							var dotv = _dot_row_col(w, -1, simi, i, 1, n)
							a[i][k] = (-1.0 if k == mp else 1.0) * dotv
					iflag = true
					parsig = alpha * rho
					var pareta = beta * rho
					for j in range(1, n + 1):
						var wsig = 0.0
						var weta = 0.0
						for k in range(1, n + 1):
							wsig += simi[j][k] * simi[j][k]
							weta += sim[k][j] * sim[k][j]
						vsig[j] = 1.0 / sqrt(wsig) if wsig > 0.0 else INF
						veta[j] = sqrt(weta)
						if vsig[j] < parsig or veta[j] > pareta:
							iflag = false
					if not ibrnch and not iflag:
						jdrop = 0
						var ttemp = pareta
						for j in range(1, n + 1):
							if veta[j] > ttemp:
								jdrop = j
								ttemp = veta[j]
						if jdrop == 0:
							for j in range(1, n + 1):
								if vsig[j] < ttemp:
									jdrop = j
									ttemp = vsig[j]
						var ttemp2 = gamma * rho * vsig[jdrop]
						for k in range(1, n + 1):
							dx[k] = ttemp2 * simi[jdrop][k]
						var cvmaxp = 0.0
						var cvmaxm = 0.0
						var totalv = 0.0
						for k in range(1, mp + 1):
							totalv = _dot_row_col(dx, -1, a, k, 1, n)
							if k < mp:
								var tcon = datmat[k][np]
								cvmaxp = maxf(cvmaxp, -totalv - tcon)
								cvmaxm = maxf(cvmaxm, totalv - tcon)
						var dxsign = -1.0 if parmu * (cvmaxp - cvmaxm) > 2.0 * totalv else 1.0
						var tsum = 0.0
						for i in range(1, n + 1):
							dx[i] = dxsign * dx[i]
							sim[i][jdrop] = dx[i]
							tsum += simi[jdrop][i] * dx[i]
						if tsum != 0.0:
							for k in range(1, n + 1):
								simi[jdrop][k] /= tsum
						for j in range(1, n + 1):
							if j != jdrop:
								var tdot = _dot_row_col(simi, j, dx, -1, 1, n)
								for k in range(1, n + 1):
									simi[j][k] -= tdot * simi[jdrop][k]
							x[j] = sim[j][np] + dx[j]
						l40_cont = true
					if not l40_cont:
						ifull = _trstlp(n, m, a, con, rho, dx)
						if not ifull:
							var tnorm = 0.0
							for k in range(1, n + 1):
								tnorm += dx[k] * dx[k]
							if tnorm < 0.25 * rho * rho:
								ibrnch = true
								# break L550
							else:
								pass
						if not (ibrnch and not ifull):
							# only if we didn't break L550 via ibrnch
							pass
						# check break L550 condition
						var break_l550 = false
						if ibrnch and (not ifull):
							var tnorm2 = 0.0
							for k in range(1, n + 1):
								tnorm2 += dx[k] * dx[k]
							if tnorm2 < 0.25 * rho * rho:
								break_l550 = true
						if break_l550:
							skip_accept = true
							break # L550
						var total2 = 0.0
						var resnew = 0.0
						con[mp] = 0.0
						for k in range(1, mp + 1):
							total2 = con[k] - _dot_row_col(dx, -1, a, k, 1, n)
							if k < mp:
								resnew = maxf(resnew, total2)
						prerec = datmat[mpp][np] - resnew
						var barmu = (total2 / prerec) if prerec > 0.0 else 0.0
						if parmu < 1.5 * barmu:
							parmu = 2.0 * barmu
							var phi = datmat[mp][np] + parmu * datmat[mpp][np]
							for j in range(1, n + 1):
								var tphi2 = datmat[mp][j] + parmu * datmat[mpp][j]
								if tphi2 < phi or (tphi2 == phi and parmu == 0.0 and datmat[mpp][j] < datmat[mpp][np]):
									l140_cont = true
									break
						if not l140_cont:
							prerem = parmu * prerec - total2
							for k in range(1, n + 1):
								x[k] = sim[k][np] + dx[k]
							ibrnch = true
							l40_cont = true
				if l40_cont:
					break # out of L550, will continue L40
				if l140_cont:
					break # out of L550, will continue L140
				# L550 body after skip_vertex_ident (or fallthrough)
				if skip_accept:
					pass
				else:
					skip_vertex_ident = false
				if not skip_accept:
					var vmold = datmat[mp][np] + parmu * datmat[mpp][np]
					var vmnew = f + parmu * resmax
					var trured = vmold - vmnew
					if parmu == 0.0 and f == datmat[mp][np]:
						prerem = prerec
						trured = datmat[mpp][np] - resmax
					var ratio = 1.0 if trured <= 0.0 else 0.0
					jdrop = 0
					for j in range(1, n + 1):
						var ttemp3 = absf(_dot_row_col(simi, j, dx, -1, 1, n))
						if ttemp3 > ratio:
							jdrop = j
							ratio = ttemp3
						sigbar[j] = ttemp3 * vsig[j]
					var edgmax = delta * rho
					var lidx = 0
					for j in range(1, n + 1):
						if sigbar[j] >= parsig or sigbar[j] >= vsig[j]:
							var ttemp4 = veta[j]
							if trured > 0.0:
								var ttemp4b = 0.0
								for k in range(1, n + 1):
									var dtmp = dx[k] - sim[k][j]
									ttemp4b += dtmp * dtmp
								ttemp4 = sqrt(ttemp4b)
							if ttemp4 > edgmax:
								lidx = j
								edgmax = ttemp4
					if lidx > 0:
						jdrop = lidx
					if jdrop != 0:
						var ttemp5 = 0.0
						for i in range(1, n + 1):
							sim[i][jdrop] = dx[i]
							ttemp5 += simi[jdrop][i] * dx[i]
						if ttemp5 != 0.0:
							for k in range(1, n + 1):
								simi[jdrop][k] /= ttemp5
						for j in range(1, n + 1):
							if j != jdrop:
								var tdot2 = _dot_row_col(simi, j, dx, -1, 1, n)
								for k in range(1, n + 1):
									simi[j][k] -= tdot2 * simi[jdrop][k]
						for k in range(1, mpp + 1):
							datmat[k][jdrop] = con[k]
						if trured > 0.0 and trured >= 0.1 * prerem:
							l140_cont = true
							break
					# end L550 (do-while !endless -> no loop)
			if l40_cont:
				break # exit L140 -> L40
			if l140_cont:
				l140_continue = true
				continue
			if not iflag:
				ibrnch = false
				l140_continue = true
				continue
			if rho <= rhoend:
				status = STATUS_NORMAL
				l40_break = true
				break
			# reduce RHO
			var cmin = 0.0
			var cmax = 0.0
			rho *= 0.5
			if rho <= 1.5 * rhoend:
				rho = rhoend
			if parmu > 0.0:
				var denom = 0.0
				for k in range(1, mp + 1):
					cmin = datmat[k][np]
					cmax = cmin
					for i in range(1, n + 1):
						cmin = minf(cmin, datmat[k][i])
						cmax = maxf(cmax, datmat[k][i])
					if k <= m and cmin < 0.5 * cmax:
						var ttemp6 = maxf(cmax, 0.0) - cmin
						denom = ttemp6 if denom <= 0.0 else minf(denom, ttemp6)
				if denom == 0.0:
					parmu = 0.0
				elif cmax - cmin < parmu * denom:
					parmu = (cmax - cmin) / denom
			# L140 do-while(endless) loops
			l140_continue = true
		# L40 do-while(endless) loops
	# post loop
	if status == -1:
		status = STATUS_MAX_ITER
	for k in range(1, n + 1):
		x[k] = sim[k][np]
	return status


# --- Static helpers (kept for compatibility) ---

static func in_order(p_values: Array) -> Array:
	var fixed: Array = []
	for i in range(p_values.size() - 1):
		fixed.append(float(p_values[i]) - float(p_values[i + 1]))
	return fixed

static func less_than(p_a: float, p_b: float) -> float:
	return p_a - p_b

static func more_than(p_a: float, p_b: float) -> float:
	return p_b - p_a

static func equal_constraint(p_a: float, p_b: float) -> Array:
	return [p_a - p_b, p_b - p_a]

static func and_constraints(p_constraints: Array) -> Array:
	return p_constraints

static func resolve_param(p_state: Dictionary, p_path: Array) -> float:
	var current = p_state
	for segment in p_path:
		if current is Dictionary and current.has(segment):
			current = current[segment]
		elif current is Array and segment is int:
			current = current[segment]
		else:
			push_error("Cannot resolve param path: " + str(p_path))
			return 0.0
	return float(current)

static func set_param(p_state: Dictionary, p_path: Array, p_value: float) -> void:
	var current = p_state
	for i in range(p_path.size() - 1):
		var segment = p_path[i]
		if current is Dictionary:
			if not current.has(segment):
				current[segment] = {}
			current = current[segment]
		elif current is Array:
			current = current[segment]
	var last = p_path[p_path.size() - 1]
	if current is Dictionary:
		current[last] = p_value
	elif current is Array:
		current[last] = p_value
