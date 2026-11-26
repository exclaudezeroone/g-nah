@AGENTS.md

## Claude Code'a özel
- **Sohbet = paket:** `python3 tools/plan.py sonraki` ile sıradaki paketi al, görevleri bitirdikçe `tik` ile işaretle, paket bitince dur ve kapanış mesajını yaz. Başka pakete geçme.
- Plan dosyalarını `Read` ile **tam okuma**; gerekirse `offset`/`limit` ver.
- Büyük arama/keşif gerekmedikçe alt ajan başlatma (her biri sıfırdan bağlam yükler, token maliyetlidir).
- Ekran görüntüsü alınca `Read` ile görseli aç ve gerçekten bak; sadece dosyanın oluştuğunu kontrol etmek yetmez.
- Oturum geçici klasörünü (sistem isteminde belirtilen scratchpad) geçici betikler için kullan.
