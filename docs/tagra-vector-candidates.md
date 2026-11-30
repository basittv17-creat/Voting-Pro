# Tagra Muqabla vector tracing candidates

**Experimental; not production approved.** All twelve original PNGs remain unchanged and bundled. The new Flutter CustomPainter is not wired to the editor. The paths were traced from the original PNGs using 64-color quantization, three bounded local smoothing passes, and connected-region outlines encoded as directional path commands. The color reduction is lossy; review gradients, fine lettering, glow, edge quality, and high-resolution poster export before switching any asset. The following RMSE is from the labeled source grid, before Flutter rendering; it does not prove equivalence. No unrelated artwork, app settings, or workflows were touched.

| Sticker | Dimensions | Original bytes | Vector source bytes | Grid RGBA RMSE | Opaque RGB RMSE | Contours |
|---|---:|---:|---:|---:|---:|---:|
| 01_Royal_Gold | 366 x 329 | 228745 | 186324 | 5.76 | 7.86 | 22599 |
| 02_Comic_Burst | 370 x 322 | 207488 | 126955 | 4.71 | 7.82 | 15494 |
| 03_Green_Crown | 344 x 319 | 200432 | 144974 | 6.69 | 9.27 | 17512 |
| 04_Fire | 344 x 321 | 212466 | 194106 | 6.21 | 7.98 | 23797 |
| 05_Blue_Megaphone | 362 x 332 | 222792 | 162179 | 7.34 | 10.25 | 19374 |
| 06_Red_Brush | 370 x 332 | 203093 | 138490 | 5.44 | 8.07 | 16731 |
| 07_Gold_Trophy | 370 x 332 | 218981 | 159235 | 4.14 | 7.53 | 20940 |
| 08_Pakistan_Flag | 341 x 329 | 191556 | 120029 | 4.13 | 5.87 | 14233 |
| 09_Purple_Neon | 354 x 312 | 212670 | 150491 | 7.8 | 10.44 | 17861 |
| 10_Ice_Blue | 369 x 313 | 235835 | 209737 | 5.76 | 7.68 | 26571 |
| 11_Royal_Ribbon | 358 x 311 | 205771 | 145314 | 6.28 | 8.54 | 17255 |
| 12_Pink_Neon | 365 x 310 | 218994 | 148921 | 7.4 | 10.62 | 18022 |

Total candidate Dart data source: 1886755 bytes versus 2558823 original PNG bytes. This is not an APK measurement. The paths use signed deltas for contour origins, compact orthogonal line commands, ARGB colors, and even-odd fill. The native-size test checks alpha and RMSE. Next: Flutter analyze/test; side-by-side review at native and export sizes; rendering performance; same-configuration APK/AAB measurements. Only after the gates pass should the candidate replace PNG references in the gallery, canvas and legacy saved IDs. Do not merge as a completed migration.
