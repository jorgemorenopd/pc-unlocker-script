# pc-unlocker-script
Um script BAT simples pra neutralizar restrições comuns em PCs corporativos (Defender, Intune, UAC, USBs, proxies etc.). Testado em VM!

## O Que Faz?
- Desabilita Defender e SmartScreen.
- Mata processos Intune teimosos.
- Libera UAC, downloads em browsers e mais.

## Como Usar?
1. Salva como .bat.
2. Roda como Administrador.
3. Reboota pra aplicar.

## Avisos
- Use só em ambientes controlados (VM ou lab).
- Reverta com `sfc /scannow` + `gpupdate /force`.
- Não é pra uso em produção – pode dar merda com compliance!
