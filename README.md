# Magazin

Joc Roblox: un shopkeeper trebuie să-și dea seama care dintre clienți sunt NPC-uri și care sunt jucători veniți la furat.

![Previzualizare](docs/preview.png)

![Scena câștigătorilor și meniul de emote-uri](docs/emotes.png)

![Cele trei hărți](docs/maps.png)

*Imaginile sunt randări aproximative făcute din codul jocului, nu capturi din Roblox.*

## Cum se joacă

| Rol | Ce face |
| --- | --- |
| **Hoț** | Primește o listă de produse. Le ia de pe raft (**E**), le ascunde în haină (**F**) și iese pe ușă. Pornește fără nimic în inventar. |
| **Shopkeeper** | Are mătură și taser. Se uită și pe camere (**C**). |
| **NPC** | Se plimbă, ia produse, se răzgândește, se scotocește prin buzunare, plătește și pleacă. |
| **Momeală** | Hoțul prins se întoarce ca un client cinstit, cu altă ținută. Dacă shopkeeper-ul îl lovește, pierde reputație. |

- **Mătura** scoate la iveală ce are ascuns un hoț. Pe un nevinovat costă 8 reputație.
- **Taserul** arestează. Pe un nevinovat costă 20. Are 3 încărcături, care revin în timp.
- La **0 reputație** shopkeeper-ul e concediat și hoții câștigă. Fiecare client care plătește aduce 1 punct înapoi.
- Hoții câștigă și dacă scapă cel puțin jumătate dintre ei.
- Când ceva e ascuns, shopkeeper-ul află după 5 secunde de pe ce culoar lipsește.
- Din când în când e **reducere** (NPC-urile aleargă la un raft) sau **pană de curent**.
- Banii (coins) se câștigă la finalul rundei. Cumpără emote-uri de victorie și uniforme de shopkeeper; niciunele nu dau avantaj.
- La final, câștigătorii dansează pe scenă, în ținutele pe care le-au purtat în rundă.
- Dacă sunt puțini jucători, jocul completează cu boți. Merge și de unul singur, în ambele roluri.

## Pornire

**Varianta rapidă:** `rojo build -o Magazin.rbxl`, deschizi fișierul în Roblox Studio și apeși Play.

**Varianta pentru lucru la cod:**

1. Instalezi [Rokit](https://github.com/rojo-rbx/rokit), apoi `rokit install` în folderul proiectului.
2. `rojo serve`
3. În Studio, pluginul Rojo → Connect.

Pentru salvarea banilor, jocul trebuie publicat și activat *Game Settings → Security → Enable Studio Access to API Services*. Fără asta merge, dar nu salvează.

### Taste de test (doar în Studio)

| Tastă | Efect |
| --- | --- |
| F6 | sare peste faza curentă |
| F7 | schimbă rolul la următoarea rundă solo |
| F8 | pornește o reducere |
| F10 | pană de curent |

## Ce schimbi și unde

| Vreau să schimb | Fișier |
| --- | --- |
| durate, viteze, pedepse, premii | `src/shared/Config.luau` |
| hărți (câte NPC-uri, viteza shopkeeper-ului, culori, nume) | `src/shared/Maps.luau` |
| forma magazinelor (raioane, rafturi, cabine) | `PLANS` din `src/shared/Layout.luau` |
| lista de produse | `src/shared/Products.luau` |
| modelele 3D ale produselor | `src/shared/ProductModels.luau` |
| emote-uri și prețurile lor | `src/shared/Emotes.luau` |
| decorul (baloane, colț de joacă, mascote) | `src/server/Systems/Decor.luau` |
| ținute și uniforme | `src/shared/Outfits.luau` |
| texte (limba se alege cu `Language` din `Config.luau`; acum engleză) | `src/shared/Strings.luau` |
| sunete | `src/shared/Sounds.luau` |

O hartă nouă înseamnă un plan nou în `PLANS` și o intrare în `Maps.luau`. Drumurile NPC-urilor, casele și camerele se fac singure, iar testele verifică dacă se poate ajunge peste tot.

## Clasamentul

În meniul din lobby e fila **Leaderboard**, cu trei topuri (evadări, hoți prinși, victorii), pe săptămână și dintotdeauna. Topul săptămânii o ia de la zero luni, la 00:00 UTC. Primii 5 se văd și pe fațada din lobby.

- Contează doar rundele cu jucători adevărați de partea cealaltă; cele cu boți nu.
- Locul exact se știe pentru primii 100 (atât dă Roblox); ceilalți își văd scorul și cât le lipsește.
- Ca să meargă în Studio, activează *Game Settings → Security → Enable Studio Access to API Services*.

Primii 3 din fiecare top primesc luni monede (300 / 200 / 100, o singură dată, cel mai bun loc) și o coroană. Coroana se vede doar în lobby; în magazin i-ar da de gol.

## Înainte de publicare

1. **Sunetele.** Încarci fișierele din `audio/` pe create.roblox.com și scrii numărul fiecăruia în `src/shared/Sounds.luau`, la `UPLOADED`. Fără ele jocul folosește sunetele incluse în Roblox și nu are muzică. Toate sunt compuse pentru jocul ăsta.
2. **Insignele.** Le creezi pe create.roblox.com și pui numerele în `Config.Badges`: prima evadare, primul hoț prins, prima victorie, 10 victorii.
3. **Statisticile** apar singure în Creator Dashboard, la Analytics: pașii primei runde, cine câștigă pe fiecare hartă (`RoundEnd`), când pleacă lumea (`Left`), monedele.

## Controller

A alege, B înapoi, X deschide meniul, L1/R1 schimbă fila, Y votează în lobby și ascunde produsul în magazin, L3 aleargă, D-pad sus deschide camerele.

## Hărțile

| Hartă | Ce are special |
| --- | --- |
| **Corner Shop** | Un magazin de cartier cât se poate de banal, cu tavan jos și pereți bej. Șefa e pisica de pe tejghea. În spate e un depozit fără camere, cu lăzi după care te ascunzi. |
| **Sneakies** | Supermarketul vesel și colorat, cu piață de fructe, brutărie și loc de joacă. Mascota e un raton. |
| **Cloudies** | Hipermarket serios, ca în viața reală: tavan industrial, panouri albastre, paleți, relații clienți. Are jucării, electronice, haine și cabine de probă, unde intri și ieși cu altă ținută. Le folosesc și NPC-urile. |

Magazinele serioase au glumele ascunse în detalii: afișe, palmieri de plastic, un client care așteaptă de foarte mult timp. Textele lor sunt în `Strings.luau`, la `joke_...`.

## Structură

```text
src/shared   reguli și date (fără API Roblox, deci testabile)
src/server   tot ce decide: runde, NPC-uri, shopkeeper, salvări
src/client   doar arată și cere: interfață, cameră, sunete
tests        teste + runde întregi simulate
```

**De ce nu se vede cine e jucător:** NPC-urile și jucătorii ies din același șablon, cu aceleași ținute, viteze, animații (rulate de server pentru toți) și sunete de pași. Numele, bulele de chat, emote-urile și săritura sunt oprite.

**Limită cunoscută:** Roblox îi spune fiecărui client ce personaj aparține cărui jucător. Cineva cu un program de trișat poate citi asta; un jucător obișnuit, nu.

## Verificări

```sh
lune run tests/logic            # regulile
lune run tests/sim              # runde întregi, într-un Roblox simulat
lune run tests/sim balance 20   # cine câștigă, boți contra boți
stylua --check src tests && selene src
```

Simularea rulează codul adevărat, dar nu și fizica, animațiile sau rețeaua Roblox. Pe acelea le verifici în Studio.
