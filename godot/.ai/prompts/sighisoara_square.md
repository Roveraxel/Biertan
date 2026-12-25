# Sighișoara: plan de curățare

Bazat pe capturi făcute azi din joc. Referința pentru toate prompturile: `referinta_piata.png`.

## 1. Ce strică imaginea

| Ce | Ce se vede | De ce rupe scena |
|---|---|---|
| **Umbrelele de terasă** | Patru parasoluri roșii și portocalii, cu mese rotunde pe un picior | Mobilier de cafenea din 2020 într-o piață din 1521. Sunt și cele mai saturate pete de pe ecran, deci ochiul merge la ele înaintea oricărui personaj. |
| **Mesele și scaunele** | Picioarele, umbra și spătarele sunt aceeași pată neagră | Fără planuri separate de lumină, forma se topește. Scaunele au înălțimi diferite între ele. |
| **Tarabele** | Marfa e un amestec de puncte; copertina are dungi care tremură; taraba din stânga e aproape neagră | La mărimea asta încap 5–7 obiecte mari. Pictura încearcă 40 mici. |
| **Personajele** | Pixeli clari, contur de 1 pixel, lumină albă, de sus | Pictura are contur gros de 4–5 pixeli și lumină caldă din stânga. Personajele par lipite peste ea. |
| **Fețele** | 3–4 pixeli pentru toată fața | La 64 px pe personaj nu încape o față. Omul trebuie recunoscut după siluetă, pălărie și culoare. |
| **Caldarâmul** | Pietrele își schimbă mărimea și direcția de la o zonă la alta; e la fel de contrastat ca obiectele | Solul se bate cu personajele. |
| **Iarba** | Triunghiuri cu margine dreaptă, verde aprins | Arată a decupaj. Lipsesc bordura și iarba călcată. |
| **Umbrele** | Obiectele pictate au umbră într-o parte, personajele au un oval sub picioare | Două surse de lumină în aceeași scenă. |
| **Pete rămase** | Liniuță roșie lângă vânător, semne negre pe iarbă | Resturi de generare și de decupaj. |
| **HUD** | Textul galben „Health 2 (Q)” e din versiunea publicată | Înlocuit deja în versiunea nouă. |

Clădirile, zidul, turnurile și copacii rămân. Ele țin scena.

## 2. Reguli fixe

- **Unghi:** izometric 2:1, camera la 30° deasupra orizontului. Un cerc pe pământ are înălțimea jumătate din lățime. Verticalele rămân verticale, fără punct de fugă.
- **Scară:** un om are 64 px. Ușa 80, masa 28, banca 18, taraba 110 cu tot cu copertină, butoiul 34.
- **Pixeli:** o singură densitate, 1 pixel de artă = 1 pixel de personaj. Fără margini netezite, fără gradient.
- **Contur:** 2 px `#1a1410` la exterior, 1 px în interior, în culoarea materialului, mai închisă.
- **Lumină:** soare cald din stânga sus. Trei tonuri pe material: lumină, bază, umbră. Umbra cade spre dreapta jos, o formă cu margine tare, `#2a2433` la 45 %, lungă cât jumătate din obiect.
- **Contrast:** solul stă între 35 % și 55 % luminozitate. Peste 75 % și sub 15 % sunt rezervate oamenilor și obiectelor cu care vorbești.
- **Detaliu:** nimic mai mic de 3 px. Marfa se desenează ca 5–7 forme mari.
- **Epocă:** 1521. Lemn, in, lână, fier, lut, răchită. Fără parasoluri, scaune cu spătar curbat, sticlă la terasă.

**Paletă**

| Material | Lumină | Bază | Umbră |
|---|---|---|---|
| Piatră | `#ad9775` | `#7c705c` | `#494037` |
| Lemn | `#945032` | `#6b4a30` | `#2e221b` |
| Țiglă și roșu | `#a8432c` | `#703c2a` | `#552d24` |
| Iarbă | `#727d3f` | `#536035` | `#374329` |
| Tencuială și in | `#e3d3ac` | `#c3ac81` | `#948262` |
| Accent, doar pentru oameni | `#961c1e` | `#2f4a6b` | `#1a1410` |

## 3. Prompturi

Atașează `referinta_piata.png` la fiecare. Gemini nu face fundal transparent real, așa că cer magenta curat și îl decupez eu. Gemini nu are câmp separat pentru promptul negativ, de aceea lista „Avoid” e în text; în PixelLab pune-o la negative prompt.

### A. Piața goală (primul, cel mai important)

```
Edit the attached picture. Keep the camera, the framing, every building, the tree, the clock tower and the walls exactly as they are.
Remove from the square: all parasols, round tables, chairs, market stalls, barrels, crates, baskets, sacks and flower tubs. Continue the ground underneath them.
Repaint the ground of the square as one consistent surface: medieval river-stone cobbles, rounded, all about the same size, laid in rows that run in one direction, with a shallow stone gutter crossing the square. Low contrast: the joints are only slightly darker than the stones. Colours of the stones: #ad9775, #7c705c, #494037.
Where grass meets stone, use a row of kerb stones and a strip of trodden bare earth. Grass colours #727d3f, #536035, #374329.
Pixel art with crisp hard-edged pixels, flat colour areas, three tones per material, warm sunlight from the upper left.
Avoid: new objects, people, text, blur, soft gradients, noise, vignette, puddles, reflections, changes to buildings, change of camera.
Output 16:9, highest resolution.
```

### B. Tarabe

```
Asset sheet of 4 medieval Saxon market stalls, Transylvania, year 1521, in the drawing style of the attached picture.
1. Butcher: plank table, linen awning, 3 hanging sausages, 1 ham, chopping block with cleaver.
2. Potter: two shelves, 6 large clay jugs and bowls, no awning.
3. Greengrocer: awning in undyed linen, 5 baskets: cabbages, onions, apples, turnips, beans.
4. Cloth merchant: striped awning in dull red #703c2a and linen #c3ac81, 5 folded bolts of wool.
Each stall seen from the same 2:1 isometric camera, 30 degrees above the horizon, its front facing lower left. Same scale for all. Goods drawn as a few large readable shapes. All four table legs visible and separate from the shadow.
Pixel art, hard pixel edges, 2 pixel outline #1a1410, three tones per material, warm sunlight from the upper left.
Flat pure magenta background #FF00FF, wide empty space between objects, no ground and no cast shadow.
Avoid: people, text, signs, blur, gradient, glow, tiny clutter, merged objects, black undersides, modern crates, plastic, perspective vanishing point.
```

### C. Mesele hanului (în locul teraselor cu umbrele)

```
Asset sheet of outdoor furniture for a Transylvanian Saxon inn, year 1521, in the drawing style of the attached picture.
1. Long trestle table with 2 benches, 3 pewter mugs and 1 loaf on it.
2. The same table and benches, empty, turned 90 degrees.
3. Upright barrel used as a table, with 2 three-legged stools.
4. A linen sheet stretched on four wooden poles as a sunshade, undyed #c3ac81, over one trestle table.
5. Single bench. 6. Single three-legged stool.
2:1 isometric camera, 30 degrees above the horizon. Table height is less than half of a standing man, bench height half of the table. Every leg is separate and readable, with a visible gap between legs.
Pixel art, hard pixel edges, 2 pixel outline #1a1410, three tones per material, wood #945032, #6b4a30, #2e221b, warm sunlight from the upper left.
Flat pure magenta background #FF00FF, wide empty space between objects, no ground and no cast shadow.
Avoid: parasols, umbrellas, round pedestal tables, chairs with backs, glass, tablecloth lace, people, text, blur, gradient, black undersides, melted or fused legs.
```

### D. Oameni

Pentru PixelLab, 8 direcții, 64 px. Schimbă doar rândul al doilea.

```
Full body townsman, Transylvanian Saxon, year 1521, standing, 2:1 isometric game sprite.
Butcher: broad, bald, grey moustache, bloodstained linen apron over a rust-brown tunic, sleeves rolled up.
Readable silhouette, one strong colour area, head slightly large, eyes as two dark pixels, no other facial detail except beard or moustache.
64 pixels tall, 2 pixel dark outline #1a1410, three tones per material, warm sunlight from the upper left, matte wool, linen and leather.
Negative: thin outline, white rim light, anti-aliasing, gradient, realistic face, fantasy armour, modern clothes, buttons, glasses, weapon, ground, shadow, text.
```

Rândul al doilea pentru ceilalți:

- `Innkeeper: grey hair to the shoulders, dark green waistcoat, white shirt, clay mug in the right hand.`
- `Market woman: white linen headscarf, dark blue skirt, basket of leeks on the left arm.`
- `Guild clerk: blue wool coat to the knee, flat black cap, leather purse on the belt.`
- `Town guard: dull red tabard, simple iron kettle helmet, halberd held upright.` (scoate „weapon” din Negative)

### E. Butoaie, lăzi, saci

```
Asset sheet of 8 medieval street props, year 1521, in the drawing style of the attached picture: closed barrel, open barrel of apples, wooden crate, two stacked crates, tied grain sack, wicker basket of cabbages, stack of split logs, stone water trough.
2:1 isometric camera, 30 degrees above the horizon, same scale for all, barrel height is half of a standing man.
Pixel art, hard pixel edges, 2 pixel outline #1a1410, three tones per material, warm sunlight from the upper left.
Flat pure magenta background #FF00FF, wide empty space between objects, no ground and no cast shadow.
Avoid: flower pots, people, text, blur, gradient, black undersides, tiny clutter, merged objects.
```

## 4. Ce se repară în motor

| Reparație | Cum | Stare |
|---|---|---|
| HUD ilizibil | Cerneală `#1a1618` pe hârtie, contrast de aproximativ 14:1; viața e o bară hașurată | făcut |
| Personaje prea albe | `modulate` cald, `#fff0d8`, și umbră rece doar când stau în umbra unei case | de făcut |
| Contur subțire la personaje | Shader: încă 1 pixel de `#1a1410` în jurul siluetei | de făcut |
| Umbre diferite | Ovalul devine o umbră înclinată spre dreapta jos, aceeași culoare ca în pictură | de făcut |
| Solul concurează | Pe masca de mers: contrast −20 %, saturație −15 % | de făcut |
| Pete întunecate | Vignetă și raza de lumină oprite ziua, păstrate noaptea | de făcut |
| Pixeli de mărimi diferite | Pictura redusă la densitatea personajelor, cu filtru nearest | de făcut, după piața goală |

## Ordinea

1. Tu: promptul A, apoi B și C.
2. Eu: decupez, așez, pun coliziunile și umbrele.
3. Oamenii vin după, ca să fie potriviți cu scena nouă.
