# POTATO HUB

Roblox executor hub. **Click potato inject** → grafik langsung jadi kentang, FPS naik.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Zdevlops/POTATO-HUB/main/potato-hub.lua"))()
```

`RightShift` = show / hide. Drag header buat pindah, tombol `−` buat minimize.

## Page 1 — Kentang Optimizer

- **CLICK POTATO INJECT**: satu klik matikan shadow, post fx, atmosphere, partikel, tekstur, terrain quality, set FOV 80.
- Status bar: mode (NORMAL / KENTANG MODE) + FPS + ping live.
- **Kill switch**: 5 toggle buat pilih apa saja yang dimatikan. Diubah saat mode aktif = langsung re-apply.
- **Tuning**: slider Field of View, tombol `Restore semua`.
- Semua properti asli di-snapshot dulu, jadi `NORMAL` mengembalikan kondisi awal persis.

## Page 2 — Shader

Port dari [EVADE-SHADERS](https://github.com/Zdevlops/EVADE-SHADERS).

6 preset: Joevan HD, Pink Circus, Sunset Amber, Tokyo Dusk, Aurora Night, Neon Green.
Fine tune: Brightness, Saturation, Warmth. `Restore lighting` balikin efek ke kondisi awal game.

## Catatan

- Potato mode menang atas shader lewat `Enabled` saja — nilai preset tidak pernah dinolkan, jadi keluar dari potato mode shader balik utuh.
- Ping **diukur**, bukan dikurangi. Script client tidak bisa memotong latency jaringan; yang bisa ditekan itu beban render (FPS).
