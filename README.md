# Yedi Büyük Günah

Godot 4.7 + GDScript. Tasarım kararları: [docs/tasarim.md](docs/tasarim.md)

```
godot --path .                                   # oyunu aç (veya Godot'ta projeyi içe aktarıp F5)
godot --headless --path . -s tests/run_tests.gd  # mantık testleri
godot --headless --path . -s tests/ui_smoke.gd   # arayüz duman testi
```

Klasörler: `scripts/core` (kurallar, UI'dan bağımsız), `scripts/data` (kart), `scripts/ui` (ekranlar), `tests`, `docs`.
