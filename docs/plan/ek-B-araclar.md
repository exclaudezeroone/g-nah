# Ek B: Araçlar ve MCP Seçenekleri
> Hepsi **önce küçük pilotla** denenir; kalite kapısını (F8.4) geçemeyen araç bırakılır. Bir araç kurmadan önce kullanıcı onayı al. Sürümleri ve gereksinimleri README'den **kurulumdan önce** doğrula.

| Araç | Ne işe yarar | Not |
|---|---|---|
| **Aseprite** | Sektör standardı piksel editörü + animasyon | Ücretli; CLI ile dışa aktarım betiklenebilir |
| **LibreSprite / Pixelorama** | Ücretsiz alternatifler | Pixelorama Godot ile yazılmış, açık kaynak |
| `diivi/aseprite-mcp` (Python) | Aseprite'ı MCP ile sürer (≈100+ araç: çizim, katman, animasyon, dışa aktarma) | Aseprite kurulu olmalı |
| `willibrandon/pixel-mcp` (Go, MIT) | Aseprite 1.3+ ile piksel sanatı/animasyon | Aseprite 1.3.10+ önerilir |
| `aseprite-live-mcp` | Canlı editör bağlantısı | Python 3.10+, `uvx` ile |
| `adrianoamaral/pixel-mcp` | Tarayıcı tuvalinde programatik piksel çizimi | Aseprite gerekmez; sınırlı |
| **PixelLab MCP** | Metinden piksel karakter/öğe, 4–8 yönlü, iskeletli animasyon | **API anahtarı + ücret**; üretken yapay zekâ → **Steam bildirimi** |
| Figma MCP (bağlı) | Konsept, arayüz taslağı, vektör/görsel üretimi | Piksel ızgarasına **elle dönüştürülmeli** |
| **GodotSteam (GDExtension)** | Steamworks'e Godot erişimi | Eklenti türlerini karıştırma |
| **gdtoolkit** | GDScript lint/biçim | Yalnızca geliştirme aracı |
| **FMOD** (isteğe bağlı) | Gelişmiş uyarlanabilir müzik | Önce Godot `AudioStreamInteractive` dene |
| **Reaper / Audacity / sfxr tabanlı araçlar** | SFX üretimi/düzenleme | Lisans kontrolü |
| **Git LFS** | Büyük `.aseprite`/ses dosyaları | Depo büyürse |
| `palette_lint` (kendi aracımız) | Palet denetimi | F8.3.2 |
