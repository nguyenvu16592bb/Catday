module main

// Lời giải gợi ý 100 màn, sinh bằng tests/gen_hint.v (solver ngẫu nhiên +
// kiểm chịu lệch nhịp +-0.3s). t = giây cắt, a/ia + b/ib = dây/điểm dây
// đường gợi ý đi qua, dx/dy = hướng vuốt khi cắt một dây.
const hint_plans = [
	[HintCut{ t: 2.292, a: 1, ia: 1, b: 0, ib: 8, dx: -0.868, dy: 0.497 }, ], // màn 1 robust 7/7
	[HintCut{ t: 0.896, a: 0, ia: 8, b: 0, ib: 9, dx: 1.000, dy: 0.000 }, ], // màn 2 robust 7/7
	[HintCut{ t: 2.754, a: 0, ia: 3, b: 0, ib: 2, dx: 1.000, dy: 0.000 }, HintCut{ t: 3.704, a: 1, ia: 1, b: 1, ib: 11, dx: 1.000, dy: 0.000 }, ], // màn 3 robust 7/7
	[HintCut{ t: 0.796, a: 0, ia: 6, b: 0, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 4 robust 7/7
	[HintCut{ t: 1.192, a: 0, ia: 4, b: 0, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 5 robust 7/7
	[HintCut{ t: 1.892, a: 0, ia: 8, b: 0, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 6 robust 7/7
	[HintCut{ t: 0.908, a: 0, ia: 5, b: 0, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 7 robust 7/7
	[HintCut{ t: 3.358, a: 0, ia: 2, b: 1, ib: 3, dx: -0.646, dy: 0.763 }, ], // màn 8 robust 7/7
	[HintCut{ t: 0.583, a: 1, ia: 2, b: 1, ib: 5, dx: 1.000, dy: 0.000 }, HintCut{ t: 4.462, a: 0, ia: 6, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 9 robust 7/7
	[HintCut{ t: 2.021, a: 2, ia: 9, b: 0, ib: 4, dx: -0.962, dy: -0.271 }, ], // màn 10 robust 7/7
	[HintCut{ t: 3.587, a: 1, ia: 10, b: 0, ib: 7, dx: -0.996, dy: -0.085 }, ], // màn 11 robust 7/7
	[HintCut{ t: 4.521, a: 0, ia: 2, b: 1, ib: 5, dx: 0.982, dy: 0.187 }, ], // màn 12 robust 7/7
	[HintCut{ t: 3.704, a: 0, ia: 7, b: 0, ib: 10, dx: 1.000, dy: 0.000 }, ], // màn 13 robust 7/7
	[HintCut{ t: 4.083, a: 0, ia: 7, b: 0, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 14 robust 7/7
	[HintCut{ t: 0.833, a: 1, ia: 9, b: 0, ib: 3, dx: -0.866, dy: -0.501 }, ], // màn 15 robust 7/7
	[HintCut{ t: 3.996, a: 0, ia: 8, b: 0, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 16 robust 7/7
	[HintCut{ t: 4.642, a: 2, ia: 4, b: 1, ib: 8, dx: -0.941, dy: 0.339 }, HintCut{ t: 5.750, a: 3, ia: 1, b: 0, ib: 1, dx: -1.000, dy: 0.000 }, ], // màn 17 robust 7/7
	[HintCut{ t: 2.567, a: 0, ia: 5, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, HintCut{ t: 4.183, a: 1, ia: 7, b: 1, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 18 robust 7/7
	[HintCut{ t: 4.033, a: 0, ia: 1, b: 0, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 19 robust 6/7
	[HintCut{ t: 3.129, a: 3, ia: 4, b: 1, ib: 6, dx: -0.979, dy: 0.202 }, ], // màn 20 robust 7/7
	[HintCut{ t: 2.204, a: 0, ia: 11, b: 1, ib: 6, dx: 0.933, dy: -0.360 }, ], // màn 21 robust 7/7
	[HintCut{ t: 2.038, a: 0, ia: 9, b: 0, ib: 8, dx: 1.000, dy: 0.000 }, HintCut{ t: 3.825, a: 1, ia: 7, b: 1, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 22 robust 7/7
	[HintCut{ t: 3.271, a: 0, ia: 8, b: 0, ib: 10, dx: 1.000, dy: 0.000 }, ], // màn 23 robust 6/7
	[HintCut{ t: 4.833, a: 0, ia: 9, b: 1, ib: 4, dx: 0.919, dy: -0.395 }, HintCut{ t: 7.758, a: 1, ia: 3, b: 1, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 24 robust 7/7
	[HintCut{ t: 2.521, a: 0, ia: 5, b: 1, ib: 1, dx: 0.938, dy: -0.347 }, HintCut{ t: 2.937, a: 1, ia: 5, b: 1, ib: 1, dx: 1.000, dy: 0.000 }, HintCut{ t: 4.708, a: 2, ia: 5, b: 2, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 25 robust 6/7
	[HintCut{ t: 0.642, a: 0, ia: 6, b: 1, ib: 2, dx: 0.950, dy: -0.312 }, HintCut{ t: 1.254, a: 2, ia: 2, b: 2, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 26 robust 7/7
	[HintCut{ t: 2.288, a: 0, ia: 13, b: 0, ib: 14, dx: 1.000, dy: 0.000 }, ], // màn 27 robust 7/7
	[HintCut{ t: 3.787, a: 0, ia: 6, b: 1, ib: 8, dx: 0.986, dy: 0.164 }, HintCut{ t: 5.692, a: 1, ia: 7, b: 1, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 28 robust 7/7
	[HintCut{ t: 2.925, a: 1, ia: 6, b: 0, ib: 7, dx: -0.996, dy: 0.085 }, ], // màn 29 robust 6/7
	[HintCut{ t: 3.717, a: 3, ia: 10, b: 1, ib: 3, dx: -0.945, dy: -0.328 }, HintCut{ t: 5.717, a: 0, ia: 11, b: 0, ib: 11, dx: 1.000, dy: 0.000 }, ], // màn 30 robust 7/7
	[HintCut{ t: 2.658, a: 0, ia: 4, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 31 robust 7/7
	[HintCut{ t: 1.192, a: 1, ia: 2, b: 0, ib: 9, dx: -0.926, dy: 0.377 }, ], // màn 32 robust 3/7
	[HintCut{ t: 3.342, a: 0, ia: 11, b: 0, ib: 12, dx: 1.000, dy: 0.000 }, ], // màn 33 robust 6/7
	[HintCut{ t: 3.679, a: 1, ia: 3, b: 0, ib: 4, dx: -0.995, dy: 0.104 }, HintCut{ t: 7.008, a: 2, ia: 3, b: 2, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 34 robust 5/7
	[HintCut{ t: 1.167, a: 1, ia: 7, b: 0, ib: 4, dx: -0.974, dy: -0.225 }, HintCut{ t: 3.404, a: 2, ia: 5, b: 2, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 35 robust 7/7
	[HintCut{ t: 4.662, a: 1, ia: 10, b: 2, ib: 1, dx: 0.707, dy: -0.707 }, HintCut{ t: 8.146, a: 0, ia: 8, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 36 robust 6/7
	[HintCut{ t: 5.850, a: 0, ia: 1, b: 0, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 37 robust 6/7
	[HintCut{ t: 2.613, a: 2, ia: 7, b: 2, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 38 robust 7/7
	[HintCut{ t: 1.012, a: 0, ia: 5, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 39 robust 4/7
	[HintCut{ t: 3.012, a: 2, ia: 5, b: 0, ib: 9, dx: -0.981, dy: 0.195 }, HintCut{ t: 3.929, a: 0, ia: 1, b: 0, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 40 robust 5/7
	[HintCut{ t: 2.708, a: 1, ia: 9, b: 1, ib: 8, dx: 1.000, dy: 0.000 }, HintCut{ t: 3.367, a: 0, ia: 10, b: 0, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 41 robust 7/7
	[HintCut{ t: 2.175, a: 0, ia: 8, b: 0, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 42 robust 7/7
	[HintCut{ t: 2.421, a: 0, ia: 1, b: 0, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 43 robust 7/7
	[HintCut{ t: 1.150, a: 0, ia: 7, b: 0, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 44 robust 7/7
	[HintCut{ t: 1.975, a: 0, ia: 4, b: 2, ib: 1, dx: 0.988, dy: -0.155 }, HintCut{ t: 5.937, a: 3, ia: 5, b: 3, ib: 10, dx: 1.000, dy: 0.000 }, ], // màn 45 robust 7/7
	[HintCut{ t: 3.196, a: 0, ia: 5, b: 0, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 46 robust 3/7
	[HintCut{ t: 0.621, a: 0, ia: 3, b: 2, ib: 6, dx: 0.987, dy: 0.159 }, ], // màn 47 robust 7/7
	[HintCut{ t: 4.000, a: 0, ia: 2, b: 1, ib: 8, dx: 0.946, dy: 0.325 }, ], // màn 48 robust 7/7
	[HintCut{ t: 4.558, a: 2, ia: 5, b: 0, ib: 5, dx: -1.000, dy: 0.028 }, ], // màn 49 robust 7/7
	[HintCut{ t: 2.692, a: 1, ia: 4, b: 3, ib: 7, dx: 0.985, dy: 0.173 }, HintCut{ t: 6.454, a: 0, ia: 11, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 50 robust 4/7
	[HintCut{ t: 4.312, a: 2, ia: 4, b: 0, ib: 9, dx: -0.963, dy: 0.271 }, ], // màn 51 robust 7/7
	[HintCut{ t: 4.254, a: 0, ia: 6, b: 0, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 52 robust 7/7
	[HintCut{ t: 0.858, a: 0, ia: 3, b: 1, ib: 3, dx: 1.000, dy: 0.001 }, ], // màn 53 robust 3/7
	[HintCut{ t: 2.908, a: 0, ia: 12, b: 0, ib: 8, dx: 1.000, dy: 0.000 }, HintCut{ t: 4.142, a: 1, ia: 12, b: 1, ib: 12, dx: 1.000, dy: 0.000 }, ], // màn 54 robust 7/7
	[HintCut{ t: 4.904, a: 1, ia: 7, b: 0, ib: 2, dx: -0.937, dy: -0.350 }, HintCut{ t: 5.779, a: 2, ia: 4, b: 2, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 55 robust 7/7
	[HintCut{ t: 1.292, a: 0, ia: 5, b: 0, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 56 robust 7/7
	[HintCut{ t: 1.938, a: 2, ia: 5, b: 2, ib: 7, dx: 1.000, dy: 0.000 }, HintCut{ t: 5.096, a: 1, ia: 6, b: 0, ib: 8, dx: -0.951, dy: 0.308 }, ], // màn 57 robust 7/7
	[HintCut{ t: 2.225, a: 1, ia: 4, b: 0, ib: 15, dx: -0.740, dy: 0.673 }, ], // màn 58 robust 7/7
	[HintCut{ t: 1.263, a: 2, ia: 9, b: 0, ib: 11, dx: -0.992, dy: 0.126 }, HintCut{ t: 1.788, a: 3, ia: 6, b: 3, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 59 robust 7/7
	[HintCut{ t: 3.850, a: 2, ia: 8, b: 0, ib: 6, dx: -0.995, dy: -0.102 }, HintCut{ t: 4.562, a: 0, ia: 8, b: 3, ib: 6, dx: 0.996, dy: -0.091 }, HintCut{ t: 7.867, a: 3, ia: 4, b: 3, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 60 robust 6/7
	[HintCut{ t: 2.921, a: 0, ia: 5, b: 0, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 61 robust 6/7
	[HintCut{ t: 3.383, a: 0, ia: 10, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 62 robust 7/7
	[HintCut{ t: 3.917, a: 1, ia: 3, b: 0, ib: 7, dx: -0.968, dy: 0.250 }, ], // màn 63 robust 7/7
	[HintCut{ t: 1.871, a: 0, ia: 10, b: 1, ib: 3, dx: 0.840, dy: -0.543 }, ], // màn 64 robust 7/7
	[HintCut{ t: 2.021, a: 1, ia: 5, b: 1, ib: 3, dx: 1.000, dy: 0.000 }, HintCut{ t: 3.287, a: 2, ia: 2, b: 2, ib: 4, dx: 1.000, dy: 0.000 }, HintCut{ t: 4.062, a: 0, ia: 10, b: 0, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 65 robust 7/7
	[HintCut{ t: 4.896, a: 1, ia: 1, b: 3, ib: 7, dx: 0.904, dy: 0.428 }, HintCut{ t: 6.392, a: 0, ia: 9, b: 0, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 66 robust 7/7
	[HintCut{ t: 3.358, a: 0, ia: 10, b: 0, ib: 6, dx: 1.000, dy: 0.000 }, ], // màn 67 robust 6/7
	[HintCut{ t: 3.612, a: 1, ia: 7, b: 1, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 68 robust 7/7
	[HintCut{ t: 2.946, a: 0, ia: 10, b: 1, ib: 6, dx: 0.897, dy: -0.443 }, ], // màn 69 robust 7/7
	[HintCut{ t: 0.750, a: 3, ia: 6, b: 2, ib: 5, dx: -0.993, dy: -0.121 }, HintCut{ t: 1.229, a: 1, ia: 1, b: 0, ib: 8, dx: -0.753, dy: 0.658 }, ], // màn 70 robust 7/7
	[HintCut{ t: 2.921, a: 0, ia: 2, b: 0, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 71 robust 6/7
	[HintCut{ t: 1.967, a: 0, ia: 2, b: 1, ib: 1, dx: 0.997, dy: -0.075 }, ], // màn 72 robust 5/7
	[HintCut{ t: 4.829, a: 0, ia: 11, b: 0, ib: 9, dx: 1.000, dy: 0.000 }, HintCut{ t: 7.396, a: 1, ia: 10, b: 1, ib: 9, dx: 1.000, dy: 0.000 }, ], // màn 73 robust 7/7
	[HintCut{ t: 4.696, a: 1, ia: 6, b: 1, ib: 1, dx: 1.000, dy: 0.000 }, HintCut{ t: 8.067, a: 0, ia: 8, b: 0, ib: 3, dx: 1.000, dy: 0.000 }, ], // màn 74 robust 5/7
	[HintCut{ t: 4.254, a: 1, ia: 6, b: 1, ib: 3, dx: 1.000, dy: 0.000 }, HintCut{ t: 6.117, a: 0, ia: 6, b: 0, ib: 8, dx: 1.000, dy: 0.000 }, ], // màn 75 robust 7/7
	[HintCut{ t: 1.863, a: 2, ia: 2, b: 2, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 76 robust 7/7
	[HintCut{ t: 1.613, a: 1, ia: 8, b: 1, ib: 1, dx: 1.000, dy: 0.000 }, HintCut{ t: 3.521, a: 0, ia: 12, b: 0, ib: 8, dx: 1.000, dy: 0.000 }, ], // màn 77 robust 7/7
	[HintCut{ t: 4.421, a: 0, ia: 9, b: 0, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 78 robust 3/7
	[HintCut{ t: 4.971, a: 1, ia: 4, b: 1, ib: 8, dx: 1.000, dy: 0.000 }, ], // màn 79 robust 5/7
	[HintCut{ t: 4.000, a: 1, ia: 6, b: 1, ib: 1, dx: 1.000, dy: 0.000 }, HintCut{ t: 6.542, a: 2, ia: 1, b: 2, ib: 11, dx: 1.000, dy: 0.000 }, ], // màn 80 robust 7/7
	[HintCut{ t: 3.446, a: 0, ia: 2, b: 0, ib: 11, dx: 1.000, dy: 0.000 }, ], // màn 81 robust 3/7
	[HintCut{ t: 3.125, a: 0, ia: 4, b: 0, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 82 robust 4/7
	[HintCut{ t: 0.667, a: 0, ia: 14, b: 1, ib: 6, dx: 0.724, dy: -0.690 }, ], // màn 83 robust 7/7
	[HintCut{ t: 3.354, a: 1, ia: 9, b: 0, ib: 7, dx: -0.982, dy: -0.189 }, ], // màn 84 robust 7/7
	[HintCut{ t: 0.950, a: 0, ia: 7, b: 3, ib: 7, dx: 1.000, dy: 0.007 }, ], // màn 85 robust 7/7
	[HintCut{ t: 1.046, a: 0, ia: 11, b: 0, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 86 robust 7/7
	[HintCut{ t: 4.383, a: 1, ia: 3, b: 1, ib: 3, dx: 1.000, dy: 0.000 }, HintCut{ t: 5.162, a: 0, ia: 9, b: 0, ib: 11, dx: 1.000, dy: 0.000 }, ], // màn 87 robust 7/7
	[HintCut{ t: 2.892, a: 0, ia: 7, b: 0, ib: 5, dx: 1.000, dy: 0.000 }, ], // màn 88 robust 7/7
	[HintCut{ t: 4.550, a: 1, ia: 4, b: 0, ib: 8, dx: -0.951, dy: 0.310 }, HintCut{ t: 7.837, a: 2, ia: 3, b: 2, ib: 4, dx: 1.000, dy: 0.000 }, ], // màn 89 robust 7/7
	[HintCut{ t: 3.725, a: 2, ia: 3, b: 1, ib: 2, dx: -0.986, dy: -0.168 }, HintCut{ t: 5.712, a: 0, ia: 8, b: 3, ib: 3, dx: 0.975, dy: -0.220 }, ], // màn 90 robust 7/7
	[HintCut{ t: 2.329, a: 0, ia: 6, b: 1, ib: 4, dx: 0.987, dy: -0.160 }, ], // màn 91 robust 4/7
	[HintCut{ t: 5.079, a: 0, ia: 7, b: 0, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 92 robust 6/7
	[HintCut{ t: 1.863, a: 0, ia: 8, b: 0, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 93 robust 7/7
	[HintCut{ t: 4.975, a: 1, ia: 3, b: 0, ib: 5, dx: -0.992, dy: 0.126 }, ], // màn 94 robust 5/7
	[HintCut{ t: 4.800, a: 5, ia: 6, b: 3, ib: 6, dx: -1.000, dy: -0.019 }, HintCut{ t: 5.508, a: 0, ia: 11, b: 2, ib: 10, dx: 0.998, dy: -0.061 }, ], // màn 95 robust 7/7
	[HintCut{ t: 0.787, a: 0, ia: 3, b: 0, ib: 1, dx: 1.000, dy: 0.000 }, ], // màn 96 robust 5/7
	[HintCut{ t: 3.071, a: 0, ia: 7, b: 1, ib: 9, dx: 0.990, dy: 0.144 }, ], // màn 97 robust 3/7
	[HintCut{ t: 1.146, a: 0, ia: 8, b: 0, ib: 2, dx: 1.000, dy: 0.000 }, ], // màn 98 robust 3/7
	[HintCut{ t: 1.950, a: 0, ia: 6, b: 1, ib: 12, dx: 0.918, dy: 0.397 }, HintCut{ t: 4.471, a: 2, ia: 7, b: 2, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 99 robust 7/7
	[HintCut{ t: 4.517, a: 1, ia: 10, b: 0, ib: 11, dx: -0.998, dy: 0.055 }, HintCut{ t: 6.558, a: 2, ia: 1, b: 2, ib: 3, dx: 1.000, dy: 0.000 }, HintCut{ t: 7.783, a: 3, ia: 6, b: 3, ib: 7, dx: 1.000, dy: 0.000 }, ], // màn 100 robust 7/7
]
