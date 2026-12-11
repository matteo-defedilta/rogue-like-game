# Game Design Document

> Titolo provvisorio: **Rogue-like Hunt**. Documento vivo: si aggiorna a ogni decisione di design.
> Ultima revisione: dicembre 2026 · Versione 0.1

## 1. In una frase

Un roguelike action 2D visto dall'alto in cui ogni run è una **spedizione di caccia**: attraversi un bioma generato proceduralmente, affronti mostri, rompi le loro parti per ottenere materiali e alla fine abbatti il mostro bersaglio. Torni all'accampamento, forgi armi e armature con quello che hai raccolto, e riparti per cacce più difficili.

**Riferimenti:** il combattimento e il ritmo di *Hades* e *The Binding of Isaac*, il ciclo "caccia, materiali, forgia" di *Monster Hunter*.

## 2. Pilastri

Ogni idea nuova deve rafforzare almeno uno di questi pilastri. Se ne indebolisce uno, la scartiamo.

1. **Ogni mostro è un puzzle.** I mostri hanno pattern leggibili, attacchi telegrafati, parti rompibili e debolezze. Vincere è questione di abilità e conoscenza, non solo di statistiche.
2. **Ogni run lascia qualcosa.** Anche una run fallita porta a casa materiali o progressi. Il giocatore non deve mai sentire di aver perso tempo.
3. **Il farm è mirato, non cieco.** Il giocatore sa cosa gli serve e come ottenerlo (quale mostro, quale parte rompere). La fortuna conta, ma esiste sempre una strada per ridurla.
4. **L'arma definisce lo stile.** Cambiare tipo di arma cambia davvero il modo di giocare.
5. **Rigiocabilità lunga.** Varietà procedurale, varianti dei mostri e un endgame a difficoltà crescente tengono il gioco vivo per centinaia di ore.

## 3. Ciclo di gioco

```
       ┌──────────────────────────────────────────────────────────┐
       ▼                                                          │
  ACCAMPAMENTO ──► scegli un CONTRATTO ──► SPEDIZIONE (run) ──► RITORNO
  forgia, equip,    (bioma + mostro         stanze, mostri,        materiali,
  magazzino         bersaglio + rango)      eventi, boss           monete, sblocchi
```

### 3.1 Ciclo breve (secondi): il combattimento
Muoviti, schiva con i frame di invulnerabilità, colpisci, leggi il telegrafo del nemico, punisci le sue aperture.

### 3.2 Ciclo medio (20-35 minuti): la spedizione
1. Dalla **bacheca dei contratti** scegli una caccia: bioma, mostro bersaglio, rango e modificatori. Prepari lo **zaino**: arma, armatura e consumabili presi dal magazzino (pozioni, bombe, trappole).
2. Il bioma è una mappa di **stanze generate** (stile Isaac): combattimenti con mostri minori, stanze di raccolta, eventi, un negozio itinerante, una stanza con un mini-boss.
3. Lungo la strada ottieni **potenziamenti temporanei** (vedi 5.2) che costruiscono la tua "build" per questa run.
4. Segui le **tracce** del bersaglio fino alla sua arena e lo combatti.
5. **Regola del bottino (come Monster Hunter):**
   - **Vittoria:** ottieni il bottino del mostro bersaglio (corpo, parti rotte, ricompensa del contratto) più tutto ciò che hai raccolto per strada.
   - **Sconfitta:** niente bottino del mostro bersaglio. Tieni i materiali raccolti per strada (mostri minori, raccolta) e i progressi del bestiario.
   - **In entrambi i casi** perdi solo i consumabili che hai usato; quelli non usati tornano in magazzino.
   - La tensione quindi non viene dalla paura di perdere tutto, ma dal **costo della preparazione**: ogni pozione usata è una pozione da ricomprare o ricraftare.

### 3.3 Ciclo lungo (ore): la progressione
Materiali → nuove armi e armature → contratti di rango più alto → mostri più forti e materiali più rari → endgame.

## 4. Combattimento

- **Visuale:** dall'alto con prospettiva 3/4 (come Isaac, non isometrica). È la scelta più semplice per disegnare sprite e gestire collisioni.
- **Movimento:** 8 direzioni (o analogico su gamepad), mira con il mouse o con lo stick destro.
- **Schivata:** scatto breve con frame di invulnerabilità e un piccolo tempo di recupero. È la meccanica difensiva principale.
- **Azioni:** attacco, attacco pesante o caricato, abilità speciale dell'arma, schivata, uso di un oggetto (pozione, trappola).
- **Feedback:** hitstop (micro-pausa all'impatto), scuotimento della camera, numeri di danno, flash sul nemico. In un action 2D il "game feel" conta quanto le meccaniche.
- **Salute del giocatore:** barra di salute; ci si cura con le pozioni portate nello zaino o trovate nella run.
- **Stati alterati:** veleno, paralisi, bruciatura, congelamento. Si accumulano colpendo con armi elementali, come in Monster Hunter.

### 4.1 Mostri e comportamento
- **Attacchi telegrafati:** ogni attacco pericoloso ha un'anticipazione visibile (postura, lampo, area a terra).
- **Parti rompibili:** ogni boss ha 1-3 parti (corna, coda, corazza). Romperle dà materiali extra e può cambiare il comportamento (una coda tagliata non colpisce più così lontano).
- **Fasi:** sotto certe soglie di salute il mostro si infuria (più veloce, nuovi attacchi) o si stanca (più lento, finestre di attacco più lunghe).
- **Debolezze elementali:** moltiplicatori di danno per elemento, visibili nel bestiario una volta scoperti.

## 5. Progressione

La sfida di questo progetto è far convivere due tipi di progressione: il roguelike azzera il potere a ogni run, Monster Hunter lo accumula con l'equipaggiamento. La nostra soluzione divide i ruoli:

### 5.1 Progressione permanente (meta)
- **Armi e armature forgiate** con i materiali. Definiscono **come entri** nella run: stile di gioco e statistiche di base.
- **Albero delle armi:** ogni arma si potenzia lungo un albero (Spadone di ferro → Spaccazanna → ...). Più si sale, più servono materiali rari di mostri forti.
- **Armature:** set per mostro con **abilità** (es. "Schivata +", "Resistenza al veleno"). Indossare più pezzi dello stesso set attiva bonus. *(Dopo l'MVP.)*
- **Bestiario:** completarlo rivela debolezze, tabelle di drop e sblocca contratti.
- **Accampamento:** strutture che si migliorano (fucina, mercante, laboratorio di pozioni).
- **Ranghi del cacciatore:** sbloccano biomi e mostri nuovi.

### 5.2 Progressione temporanea (run)
- **Istinti:** potenziamenti scelti tra 3 opzioni dopo alcune stanze (alla Hades): +danno elementale, schivata che lascia una scia di fuoco, colpo critico dopo una schivata perfetta... Definiscono **come vinci** questa run.
- **Consumabili trovati:** pozioni, bombe, trappole trovate durante la run, che si aggiungono a quelli portati da casa.
- **Materiali raccolti** per strada: restano tuoi anche se la caccia fallisce (vedi 3.2).

### 5.3 Equilibrio
- La difficoltà dei contratti sale per **rango** (Basso, Alto, Maestro). L'equipaggiamento migliore apre il rango successivo, ma non rende banale quello attuale: i mostri dei ranghi alti scalano.
- Il potere permanente deve restare **inferiore** a quello che si guadagna con l'abilità e gli Istinti. Se il gioco si vince solo farmando, abbiamo sbagliato.

## 6. Armi

Ogni tipo d'arma ha un moveset diverso. Per l'MVP ne bastano **3**, gli altri arrivano dopo.

| Arma | Stile | Meccanica distintiva | Fase |
|---|---|---|---|
| **Spadone** | Lento, colpi enormi | Attacco caricato a 3 livelli, ottimo per rompere parti | MVP |
| **Lame gemelle** | Rapidissimo, mobile | Modalità furia: più velocità, la schivata diventa un attacco. Ideale per elementi e stati | MVP |
| **Arco** | Distanza | Colpo caricato, frecce che si dividono, posizionamento | MVP |
| **Martello** | Impatto | Colpi alla testa che stordiscono il mostro | Dopo |
| **Lancia e scudo** | Difensivo | Parata e contrattacco, nessuna schivata ma guardia | Dopo |

**Statistiche di un'arma:** attacco, probabilità di critico, elemento e potenza elementale, rarità. Altre (affilatura, slot per gemme) le valutiamo dopo il prototipo.

## 7. Mostri e biomi

Ogni bioma ha 1 boss "bersaglio" principale, 1-2 mini-boss e 3-5 mostri minori.

| Bioma | Mostri minori (esempi) | Boss | Note |
|---|---|---|---|
| **Sottobosco umido** (MVP) | Rattospino | **Gruvak**: cinghiale corazzato che carica e scava trincee con le zanne | Debole al tuono |
| Paludi di cenere | da definire | da definire | Veleno, terreno che rallenta |
| Picchi gelati | da definire | da definire | Ghiaccio, terreno scivoloso |

**Varianti:** ogni mostro può comparire come variante (es. *Temprato*: più forte, drop esclusivi). È il modo più economico di moltiplicare i contenuti per l'endgame.

## 8. Materiali, loot e crafting

### 8.1 Fonti di materiali
- **Corpo del mostro** (ricompensa alla sconfitta): più estrazioni da una tabella pesata.
- **Parti rotte:** tabella separata, con probabilità più alte per i materiali "di quella parte" (la zanna dal muso).
- **Ricompensa del contratto:** bonus garantiti a fine caccia.
- **Raccolta:** minerali, piante, ossa nelle stanze di raccolta.

### 8.2 Rarità
Comune, Non comune, Raro, Epico, Leggendario. Esempio per il Gruvak: pelle (60%), zanna (28%), placca dorsale (10%), gemma (2%).

### 8.3 Ridurre la frustrazione del farm
- **Fortuna:** statistica (da abilità, cibo o Istinti) che aumenta il peso dei drop rari. È già implementata in `LootTable`.
- **Rottura mirata:** rompere la parte giusta alza molto le probabilità di un materiale specifico.
- **Pietà (bad luck protection):** dopo N cacce senza un materiale raro, la probabilità sale. *(Da implementare.)*
- **Scambio:** i materiali in eccesso si convertono in punti per comprare ciò che manca, a un tasso svantaggioso.

### 8.4 Crafting
Alla **fucina**: ingredienti + monete → arma nuova, oppure arma vecchia + ingredienti → potenziamento lungo l'albero.

## 9. Endgame e rigiocabilità

- **Rango Maestro** con mostri temprati e drop esclusivi.
- **Livelli di Minaccia** (come il "Calore" di Hades): modificatori opzionali che rendono la caccia più difficile in cambio di ricompense migliori.
- **Contratti a modificatori casuali:** "mostro furioso", "nessuna cura", "bioma notturno".
- **Reliquie con statistiche casuali** (stile Diablo) come loot di endgame: danno il "chase" infinito. *(Da valutare con cura per non rompere il bilanciamento.)*
- **Cacce settimanali** con seed fisso e classifica. *(Dopo il lancio.)*

## 10. Accampamento (hub)

Fucina, Mercante, Bacheca dei contratti, Magazzino, Bestiario, Area di allenamento (manichino per provare le armi), Cuoco (bonus per la prossima run). All'inizio è un menu, diventa uno spazio esplorabile più avanti.

## 11. Piattaforma e controlli

- **PC su Steam.** Tastiera e mouse più gamepad completo, compatibile con Steam Deck.
- Salvataggi locali (in futuro Steam Cloud).
- Lingue: italiano e inglese. Tutti i testi passeranno da file di traduzione prima della beta.

## 12. Stile visivo e audio

- **2D disegnato** (non pixel art), prospettiva 3/4 dall'alto, contorni leggibili, palette per bioma.
- Animazioni: inizialmente sprite sheet. Per i boss grandi valutiamo animazione a "cutout" (scheletro 2D di Godot), che costa molto meno di disegnare ogni frame.
- **Fino al prototipo divertente: solo forme geometriche e placeholder.** L'arte si fa dopo aver validato il gameplay.
- **Chi produce l'arte: decisione aperta**, da prendere entro la milestone M3. Opzioni:
  1. **Asset pack** (itch.io, Unity/Humble bundle con licenza commerciale): economici e subito pronti, ma difficile avere uno stile coerente e mostri originali.
  2. **Commissione a un artista 2D** per mostri, personaggio e biomi: il risultato migliore e più riconoscibile, è il costo maggiore. Si può limitare ai boss e usare pack per il resto.
  3. **Strumenti assistiti** (generazione con IA come base, rifinita a mano): veloce per concept e placeholder evoluti. Su Steam va dichiarato e la qualità finale va curata con attenzione.
  4. **Matteo impara gli strumenti** (Krita/Aseprite, animazione cutout in Godot): possibile per elementi semplici (UI, oggetti, effetti), difficile per i mostri.
  Probabile soluzione mista: concept assistiti per decidere lo stile, poi un artista per i boss e pack per ambienti e UI.
- Audio: effetti d'impatto curati fin da subito, musica per bioma e per i boss.

## 13. Roadmap

| Milestone | Obiettivo | Esito atteso |
|---|---|---|
| **M0 · Scheletro** | Struttura del progetto, sistemi dati, documentazione | Questo documento, CLAUDE.md, Laboratorio dati |
| **M1 · Prototipo di combattimento** | Giocatore con Spadone, Gruvak in un'arena, schivata, hitbox, parti rompibili | Capire se combattere è divertente |
| **M2 · Ciclo completo minimo** | Accampamento (menu), 1 contratto, run di 5-6 stanze, boss, loot, forgia | Il ciclo intero giocabile dall'inizio alla fine |
| **M3 · Vertical slice** | 1 bioma completo, 3 armi, 4-5 mostri, Istinti, arte coerente | Una demo che si può far provare ad altri |
| **M4 · Contenuti** | 3 biomi, armature, varianti, rango Alto | Pagina Steam e demo pubblica |
| **M5 · Endgame e lancio** | Minaccia, rango Maestro, rifinitura, localizzazione | Early Access |

## 14. Decisioni prese

| Data | Decisione |
|---|---|
| 12/2026 | **Solo single player** per ora. Niente co-op in programma. |
| 12/2026 | **Bottino alla Monster Hunter:** con la sconfitta perdi solo i consumabili usati e il bottino del bersaglio, non quello raccolto per strada (sezione 3.2). |

## 15. Domande aperte

1. **Arte definitiva:** chi la produce? Opzioni nella sezione 12.
2. **Armature nell'MVP:** servono già in M2 o bastano le armi?
3. **Titolo e ambientazione:** tono serio-epico o più leggero e colorato?
