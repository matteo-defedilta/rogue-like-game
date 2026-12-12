# Game Design Document

> Titolo provvisorio: **Rogue-like Hunt**. Documento vivo: si aggiorna a ogni decisione di design.
> Ultima revisione: dicembre 2026 · Versione 0.3 (prototipo di combattimento M1)

## 1. In una frase

Un **Monster Hunter 2D in chiave roguelike**: ogni caccia avviene in un bioma generato proceduralmente, con bivi, eventi e un mostro bersaglio che può presentarsi mutato dalla Corruzione. Torni all'accampamento con i materiali, forgi armi e armature, costruisci la tua build e riparti per cacce più difficili. All'infinito.

**Cosa prendiamo da chi:**
- **Monster Hunter** (il cuore): farm di materiali, loot, armi e armature forgiate, build basata sulle abilità, combattimento strategico contro mostri grandi.
- **Roguelike** (alla Isaac): ogni caccia è diversa e imprevedibile, quindi la rigiocabilità è infinita.
- **Hades**: la sensazione del combattimento (reattività, feedback) e i bivi del percorso.
- **Cosa NON prendiamo:** le sinergie caotiche tra oggetti alla Isaac. La build si pianifica all'accampamento, non si improvvisa nella run.

## 2. Pilastri

Ogni idea nuova deve rafforzare almeno uno di questi pilastri. Se ne indebolisce uno, la scartiamo.

1. **Ogni mostro è un puzzle.** Pattern leggibili, attacchi telegrafati, parti rompibili, debolezze. Si vince con abilità e conoscenza.
2. **La build è il tuo potere.** Tutto il potere permanente viene da armi, armature e gemme. Niente livelli del personaggio.
3. **Ogni caccia è diversa.** Mappa, bivi, eventi e mutazioni rendono diversa anche la decima caccia allo stesso mostro.
4. **Il farm è mirato e onesto.** Sai cosa ti serve e come ottenerlo (quale mostro, quale parte rompere). I drop rari sono rari, ma non crudeli.
5. **C'è sempre un gradino in più.** Corruzione scalabile, varianti e gemme perfette danno obiettivi per centinaia di ore.

## 3. Identità

- **Tono:** epico ma colorato. Mostri imponenti e biomi vivaci, con un po' di ironia nei personaggi dell'accampamento.
- **Mondo:** una **spedizione** di cacciatori sbarca in una terra selvaggia e inesplorata. Una **Corruzione** misteriosa sta mutando la fauna: i mostri diventano più forti, imprevedibili, aggressivi. È la spiegazione narrativa delle mutazioni casuali e dei mostri Corrotti dell'endgame.
- **Protagonista:** un cacciatore creato dal giocatore con poche opzioni (corporatura, colori, volto). Nessuna voce né dialoghi lunghi.
- **Storia:** leggera. Brevi dialoghi all'accampamento e un obiettivo chiaro: trovare e sconfiggere la fonte della Corruzione. Dopo il finale si apre l'endgame. **Il cuore del gioco è la rigiocabilità e il farm, non la trama.**
- **Single player.** Nessuna co-op in programma.

## 4. Ciclo di gioco

```
       ┌───────────────────────────────────────────────────────────────┐
       ▼                                                               │
  ACCAMPAMENTO ──► CONTRATTO ──► PREPARAZIONE ──► CACCIA (run) ──► RITORNO
  forgia, abilità,  bersaglio,     arma, armatura,   bioma generato,   bottino,
  migliorie         rango,         zaino di          bivi, eventi,     lire,
                    Corruzione     consumabili       mostro bersaglio  sblocchi
```

- **Ciclo breve (secondi):** combattimento. Muoviti, gestisci la stamina, schiva, leggi il telegrafo, punisci l'apertura.
- **Ciclo medio (15-25 minuti):** una caccia completa.
- **Ciclo lungo (ore):** materiali → equipaggiamento → ranghi più alti → endgame.

## 5. La caccia (struttura della run)

### 5.1 Preparazione
Dalla **bacheca dei contratti** scegli il mostro bersaglio (tra quelli sbloccati), il rango e, nell'endgame, il livello di Corruzione. Poi prepari:
- **una sola arma** per tutta la caccia;
- l'**armatura** (5 pezzi);
- lo **zaino**: consumabili presi dal magazzino (pozioni, bombe, trappole, l'eventuale oggetto che rialza). Lo zaino ha un numero limitato di slot, ampliabile migliorando l'accampamento.

### 5.2 Il bioma
- **Mappa generata** a ogni caccia: una rete di stanze. Il bersaglio non è subito visibile: lo trovi seguendo le **tracce** (impronte, segni, resti) che rivelano la direzione della sua tana.
- **Bivi con rischio e ricompensa.** All'uscita di una stanza scegli dove andare, vedendo il tipo della prossima:
  - *Vena di minerali / prato di erbe*: raccolta, nessun combattimento.
  - *Nido*: tanti mostri minori, più danni ma più materiali.
  - *Sorgente*: ti curi o recuperi un consumabile.
  - *Evento*: qualcosa di imprevisto (vedi 5.4).
  - *Scorciatoia*: arrivi prima al bersaglio, rinunciando a ciò che c'è per strada.
- **Durata:** 6-10 stanze prima dell'arena del bersaglio.

### 5.3 Il mostro bersaglio e le mutazioni
Il bersaglio può presentarsi con **0-2 mutazioni** casuali della Corruzione. Esempi:
- *Corazzato*: una parte diventa durissima finché non la rompi.
- *Furioso*: più veloce e aggressivo, ma si stanca prima.
- *Velenoso*: guadagna un attacco che avvelena.
- *Instabile*: a metà salute esplode in un'ondata di energia corrotta.

Ogni mutazione aumenta la difficoltà e aggiunge al bottino **materiali "corrotti"** speciali, che servono per le armi e armature migliori. Le mutazioni si definiscono come dati (`MutationData`), così aggiungerne è economico.

*Dopo l'MVP:* **intrusi**, cioè un secondo grande mostro che a volte compare durante la caccia e può essere evitato, affrontato o sfruttato contro il bersaglio.

### 5.4 Eventi e potenziamenti della caccia
- **Eventi** (pochi ma curati): un cacciatore ferito da aiutare, un mercante nomade, un altare corrotto che offre potere in cambio di salute, un nido abbandonato con un uovo da trasportare.
- **Potenziamenti della caccia** ("Istinti"): **2-3 per caccia**, ottenuti da eventi e stanze ricompensa, scegliendo tra 3 opzioni. Sono **piccoli** (es. "+10% danni da fuoco", "la schivata perfetta ricarica stamina", "+1 pozione") e svaniscono alla fine della caccia. Danno varietà, ma non sostituiscono la build.

### 5.5 Fine della caccia e regola del bottino
- **Un solo tentativo:** se muori, la caccia finisce. Esiste un consumabile raro e costoso, il **Talismano della seconda alba**, che ti rialza una volta. Fa parte delle scelte di preparazione.
- **Vittoria:** ottieni il bottino del mostro (corpo, parti rotte, ricompensa del contratto, materiali corrotti) più tutto ciò che hai raccolto per strada.
- **Sconfitta:** niente bottino del bersaglio. **Tieni tutto ciò che hai raccolto per strada** (mostri minori, raccolta) e i progressi del bestiario.
- **In entrambi i casi** perdi solo i consumabili che hai usato; quelli non usati tornano in magazzino.

## 6. Combattimento

- **Visuale:** dall'alto con prospettiva 3/4 obliqua (come Isaac o Enter the Gungeon, non isometrica come Hades). È la scelta più semplice per disegnare sprite e gestire collisioni: il gioco vive sul pavimento (posizioni, collisioni e colpi), e solo il disegno aggiunge l'altezza. Scelta confermata da Matteo dopo il primo playtest (dicembre 2026), provata con i placeholder in volume.
- **Movimento:** 8 direzioni (o analogico), mira con mouse o stick destro.
- **Ritmo, una via di mezzo tra Monster Hunter e Hades:** le armi pesanti ti **impegnano** (non puoi annullare un attacco a metà, quindi ogni colpo è una decisione), le armi leggere sono **reattive** e annullabili con la schivata. La scelta dell'arma cambia davvero il modo di giocare.
- **Stamina:** una barra **generosa** che si consuma con schivate, scatti e alcune mosse speciali, e si ricarica in fretta. Serve a impedire la schivata infinita, non a punire.
- **Schivata:** scatto con frame di invulnerabilità. Una **schivata perfetta** (all'ultimo istante) dà un piccolo bonus.
- **Azioni:** attacco, attacco pesante/caricato, abilità speciale dell'arma, schivata, uso di un consumabile.
- **Salute:** ci si cura con le pozioni dello zaino o trovate nella caccia.
- **Stati alterati:** veleno, paralisi, bruciatura, congelamento; si accumulano colpendo con armi elementali.
- **Feedback:** hitstop, scuotimento della camera, numeri di danno, flash. In un action 2D il "game feel" conta quanto le meccaniche.

### 6.1 Spadone nel prototipo (M1)
- **Combo** (premi il tasto successivo durante il colpo o all'inizio del recupero; i colpi alternano il verso):
  - **L → L → L:** Fendente, Spazzata, **Colpo discendente** (finale potente, x1,7).
  - **L → L → R:** Fendente, Spazzata, **Montante** (rompe bene le parti, x1,6 sulle parti).
  - **L → R:** Fendente e poi **carica di slancio**, che parte già dal livello II.
- **Colpo caricato** (attacco pesante tenuto premuto): 3 livelli (subito, 0,7 s, 1,4 s), con bagliore e suono a ogni livello. Rilasci per colpire; oltre 2,3 s parte da solo. Il livello III vale 3 volte il fendente e danneggia le parti 1,8 volte di più. Mentre carichi cammini molto piano.
- **Catena dei caricati** (come in Monster Hunter): dopo un colpo caricato, **R** fa una **Spallata** (colpo rapido di spalla con la lama piatta, x0,6, spinge indietro). Se dopo la Spallata **tieni premuto R** parte il **Colpo caricato forte**: stessi 3 livelli ma più potente (III = x3,9, x2 sulle parti) e con un bagliore bianco-azzurro. Dopo il caricato forte, R fa di nuovo la Spallata e la catena può continuare. È il modo di fare tanti danni quando il mostro è stordito o in recupero. La Spallata costa 25 di stamina; la mossa successiva della catena parte solo dopo un pezzo del recupero (35%), e anche premendo R di sfuggita la lama si carica almeno 0,35 s: premere R a ripetizione non dà più colpi istantanei.
- **Animazioni:** placeholder LPC con l'arma disegnata nei fotogrammi (spada lunga LPC: in mano mentre cammina, fendente, rovescio e affondo in 4 direzioni). Ogni mossa sceglie l'animazione dal suo `.tres` (`swing_style`): Fendente e Spazzata alternano fendente e rovescio, Montante = rovescio, Spallata = affondo, Colpo discendente e caricati = fendente con onda d'urto e polvere a terra. Durante la carica il cacciatore tiene la lama alzata con un alone che cresce col livello. È più corta di un vero spadone: lo diventerà con l'arte definitiva.
- **Impegno:** un colpo iniziato non si annulla. La schivata diventa possibile solo nella seconda metà del recupero.
- **Schivata:** scatto di 0,28 s, invulnerabile per 0,22 s, costa 25 di stamina su 100 (ricarica 20 al secondo dopo 0,9 s; serve tutto il costo per schivare). Rallentata dopo il primo playtest: prima era quasi impossibile finirla. Si passa attraverso i mostri. **Schivata perfetta** (colpo evitato nei primi 0,12 s): +30 stamina e un attimo di rallentatore.
- **Pozioni:** 3, curano 60 PV su 150 dopo 0,9 s in cui cammini piano. Se vieni colpito mentre bevi, la pozione è persa (come in Monster Hunter).
- **Rocce:** non si colpisce attraverso un ostacolo. Se tra te e il bersaglio c'è una roccia, la lama **rimbalza** (scintille, suono metallico, piccolo contraccolpo) e il recupero parte subito.
- Tutti i tempi e i valori stanno nei file `data/attacks/*.tres` e nell'Inspector delle scene: si tarano senza toccare il codice.

### 6.2 Mostri
- **Attacchi telegrafati** con anticipazione visibile.
- **Parti rompibili** (1-3 per mostro grande): romperle dà materiali extra e cambia il comportamento.
- **Fasi:** rabbia (più veloce, nuovi attacchi) e stanchezza (finestre di attacco più lunghe).
- **Debolezze elementali**, rivelate nel bestiario.

### 6.3 Gruvak nel prototipo (M1)
Il "puzzle" del Gruvak (2400 PV):
- **Carica:** una striscia rossa a terra mostra la traiettoria; il Gruvak segue il giocatore con lo sguardo per il 70% della preparazione, poi la direzione si blocca. Se sbatte contro un muro o una roccia resta **stordito per 2 s**: è l'apertura migliore, soprattutto per colpire il muso. Le rocce dell'arena servono a questo.
- **Zannata:** da vicino, un ventaglio rosso davanti a sé. Fianchi e posteriore sono sicuri.
- **Trincea:** scava e fa eruttare il terreno in una linea di cerchi rossi verso il giocatore.
- **Rabbia** sotto metà salute: ruggisce, si colora di rosso, è più veloce, prepara gli attacchi il 25% più in fretta, concatena due cariche e la trincea si apre a ventaglio (3 linee).
- **Parti:** *Muso* (punto debole, x1,3): rotto, la zannata diventa più corta e debole. *Corazza dorsale* (corazzata, x0,7): rotta, scopre la schiena, che diventa un punto debole (x1,25). Rompere una parte fa **vacillare** il Gruvak per 1,4 s e fa cadere subito un materiale.
- Dopo ogni attacco c'è un **recupero** visibile: è la finestra per colpire. Mai lo stesso attacco tre volte di fila.
- Se mentre ti insegue sbatte contro una roccia, la **aggira** invece di restarci incastrato.

## 7. Armi

**Una sola arma per caccia.** Ogni tipo ha un moveset diverso. **3 tipi per la demo, 6 al lancio**, altri con gli aggiornamenti.

| Arma | Stile | Meccanica distintiva | Fase |
|---|---|---|---|
| **Spadone** | Pesante, impegna | Attacco caricato a 3 livelli, ottimo per rompere parti | Demo |
| **Lame gemelle** | Leggero, reattivo | Modalità furia: consuma stamina, aumenta velocità e trasforma la schivata in attacco. Ideale per elementi e stati | Demo |
| **Arco** | Distanza | Colpo caricato, posizionamento, rivestimenti per le frecce | Demo |
| **Martello** | Pesante | Colpi alla testa che stordiscono il mostro | Lancio |
| **Lancia e scudo** | Difensivo | Guardia e contrattacco al posto della schivata | Lancio |
| *Da definire* | — | Un'arma originale, per esempio una catena a falce | Lancio |

**Statistiche:** attacco, critico, elemento e potenza elementale, rarità, slot per gemme. **Valori fissi:** due armi con lo stesso nome sono identiche, così la build si pianifica.

**Albero delle armi:** ogni arma si potenzia lungo un albero (Spadone di ferro → Spaccazanna → ...). I rami alti richiedono materiali rari e corrotti.

## 8. Armature, abilità e build

Il cuore della build, come in Monster Hunter. Entra già nel **primo ciclo completo (M2)**.

- **5 pezzi:** testa, busto, braccia, vita, gambe. Ogni mostro ha il suo set.
- **Abilità con livelli:** ogni pezzo dà punti in una o più abilità (es. "Schivata esperta 1", "Attacco 2"). I punti si sommano tra i pezzi; ogni abilità ha un livello massimo.
  - Esempi: *Attacco* (+danni), *Occhio critico* (+critico), *Schivata esperta* (più frame di invulnerabilità), *Maratoneta* (meno consumo di stamina), *Resistenza al veleno*, *Rompiparti* (+danno alle parti), *Fortuna* (+probabilità di drop rari).
- **Bonus set:** indossare 2 o 4 pezzi dello stesso mostro attiva un'abilità speciale (es. 4 pezzi Gruvak: "Carica inarrestabile", la schivata spinge via i mostri piccoli).
- **Valori fissi**, come le armi.
- **Gemme** (dopo l'MVP): slot su armi e armature in cui inserire gemme che aggiungono abilità. Le gemme dell'endgame hanno **statistiche casuali**: è l'unico loot con valori casuali, ed è la ricerca infinita della "gemma perfetta".

## 9. Progressione ed economia

### 9.1 Progressione
- **Niente livelli del personaggio:** tutto il potere viene dall'equipaggiamento.
- **Ranghi del cacciatore:** completare le cacce **chiave** fa salire di rango e sblocca nuovi mostri e biomi. Il rango è anche un indicatore di quanto hai giocato.
- **Mostri rari da tracce:** alcuni mostri si sbloccano trovando le loro tracce durante altre cacce.
- **Si può ricacciare qualsiasi mostro sbloccato**, sempre: è la base del farm.
- **Accampamento migliorabile** con materiali e lire: fucina (armi di livello superiore), più slot nello zaino, nuovi negozi, cucina. Secondo obiettivo di progressione, utile soprattutto nelle prime ore.
- **Bestiario:** si completa cacciando; rivela debolezze, tabelle di drop e varianti.

### 9.2 Lire
Unica moneta del gioco. Si guadagnano con le ricompense dei contratti e vendendo i materiali in eccesso. Si spendono per forgiare, comprare consumabili base e migliorare l'accampamento.

### 9.3 Materiali e loot
- **Fonti:** corpo del mostro (più estrazioni da una tabella pesata), parti rotte (tabella dedicata), ricompensa del contratto, materiali corrotti dalle mutazioni, raccolta.
- **Rarità:** Comune, Non comune, Raro, Epico, Leggendario.
- **Niente reti di sicurezza** (niente "pietà" né scambi): il raro è raro, come in Monster Hunter. In compenso le **probabilità sono un po' più generose** di MH. Esempio Gruvak: pelle 58%, zanna 28%, placca dorsale 10%, gemma **4%**. I valori si tarano giocando.
- **Strumenti per farmare meglio:** rompere la parte giusta, l'abilità *Fortuna*, alzare la Corruzione (più estrazioni e più rarità).

### 9.4 Consumabili
- **Base** (pozione, pietra per affilare, bomba piccola): si comprano con le lire.
- **Avanzati** (mega pozione, trappole, bombe elementali, Talismano della seconda alba): si **craftano** con erbe, minerali e parti di mostri raccolti. Così anche la raccolta durante la caccia ha valore.

### 9.5 Forgia
Ingredienti + lire → arma o armatura nuova, oppure arma vecchia + ingredienti → potenziamento lungo l'albero.

## 10. Endgame e rigiocabilità

- **Dopo la storia** compaiono i **mostri Corrotti**: versioni potenziate con mutazioni più forti, attacchi nuovi e materiali esclusivi.
- **Livelli di Corruzione (1-20):** prima di partire scegli il livello. Ognuno aggiunge un modificatore (più danni subiti, meno slot nello zaino, mostro più veloce, mutazioni garantite...) e migliora le ricompense. C'è sempre un gradino più alto.
- **Obiettivi di lungo periodo:** tutti e quattro.
  1. Completare il **bestiario** con tutte le varianti.
  2. **Collezionare** tutte le armi e le armature.
  3. Cercare la **gemma perfetta** con statistiche casuali.
  4. **Titoli e trofei** (es. "100 Gruvak cacciati", "Gruvak senza subire danni"), collegati agli achievement di Steam.
- **Caccia settimanale** (dopo il lancio): stesso seed e stesse mutazioni per tutti, con classifica su Steam.

## 11. Mostri e biomi

Ogni bioma ha 1-2 mostri grandi cacciabili come bersaglio e 3-5 mostri minori.

| Bioma | Mostri minori (esempi) | Mostri grandi | Note |
|---|---|---|---|
| **Sottobosco umido** (demo) | Rattospino | **Gruvak**: cinghiale corazzato che carica e scava trincee con le zanne | Debole al tuono |
| Paludi di cenere | da definire | da definire | Veleno, terreno che rallenta |
| Picchi gelati | da definire | da definire | Ghiaccio, terreno scivoloso |
| Cuore della Corruzione | — | Boss finale della storia | Si apre a fine storia |

## 12. Accampamento (hub)

Fucina, Mercante, Bacheca dei contratti, Magazzino, Bestiario, Area di allenamento (manichino per provare le armi), Cucina (bonus per la prossima caccia). All'inizio è un menu; diventa uno spazio esplorabile più avanti.

## 13. Piattaforma e controlli

- **PC su Steam.** Tastiera e mouse più gamepad completo, compatibile con Steam Deck.
- Salvataggi locali, in futuro Steam Cloud.
- Lingue: italiano e inglese, con tutti i testi in file di traduzione prima della beta.

## 14. Stile visivo e audio

- **2D disegnato** (non pixel art), prospettiva 3/4 dall'alto, palette colorata per bioma, contorni leggibili.
- Animazioni: sprite sheet; per i mostri grandi valutiamo l'animazione **cutout** (scheletro 2D di Godot), che costa molto meno di disegnare ogni frame.
- **Fino alla decisione sull'arte: solo placeholder.** Dal 12/2026 i placeholder sono sprite **pixel art LPC** (Liberated Pixel Cup) presi da OpenGameArt: famiglia coerente in vista 3/4 con personaggi, animali e tile. Non sono lo stile finale (che resta 2D disegnato): servono a rendere il prototipo leggibile e credibile. Licenza CC-BY-SA/GPL: vanno citati gli autori (`assets/sprites/lpc/CREDITS_LPC.md`) e vanno sostituiti prima del lancio.
- **Chi produce l'arte: decisione aperta**, da prendere entro la milestone M3. Opzioni:
  1. **Asset pack** con licenza commerciale: economici e subito pronti, ma difficile avere uno stile coerente e mostri originali.
  2. **Commissione a un artista 2D**: il risultato migliore, al costo maggiore. Si può limitare ai mostri grandi.
  3. **Strumenti assistiti** (IA come base, rifinita a mano): veloci per concept e placeholder evoluti. Su Steam va dichiarato.
  4. **Matteo impara gli strumenti** (Krita, animazione cutout in Godot): realistico per UI, oggetti ed effetti, difficile per i mostri.
  Probabile soluzione mista: concept assistiti per decidere lo stile, un artista per i mostri grandi, pack per ambienti e UI.
- Audio: effetti d'impatto curati fin da subito, musica per bioma e per i mostri grandi.

## 15. Roadmap

| Milestone | Obiettivo | Esito atteso |
|---|---|---|
| **M0 · Scheletro** ✓ | Struttura del progetto, sistemi dati, documentazione | Fatto |
| **M1 · Prototipo di combattimento** (in prova) | Giocatore con Spadone, stamina e schivata; Gruvak in un'arena con parti rompibili | Capire se combattere è divertente |
| **M2 · Ciclo completo minimo** | Accampamento (menu), contratto, zaino, caccia di 6-8 stanze con bivi, bersaglio, bottino, forgia di armi e **armature con abilità** | Il ciclo intero giocabile |
| **M3 · Vertical slice** | 1 bioma completo, 3 armi, 4-5 mostri, mutazioni, eventi, Istinti, decisione e prime prove sull'arte | Una demo da far provare |
| **M4 · Contenuti** | 3 biomi, gemme, intrusi, rango alto, storia | Pagina Steam e demo pubblica |
| **M5 · Endgame e lancio** | Mostri Corrotti, Corruzione 1-20, trofei, 6 armi, localizzazione | Early Access |
| **Dopo il lancio** | Caccia settimanale, nuove armi e mostri | Gioco vivo nel tempo |

## 16. Decisioni prese

| Data | Decisione |
|---|---|
| 12/2026 | Solo single player. |
| 12/2026 | Bottino alla Monster Hunter: con la sconfitta perdi i consumabili usati e il bottino del bersaglio, tieni ciò che hai raccolto per strada. |
| 12/2026 | Tono epico ma colorato; spedizione in una terra selvaggia minacciata dalla Corruzione; storia leggera; protagonista personalizzabile. |
| 12/2026 | Build da armi, armature con abilità e gemme. Niente livelli del personaggio. Armi e armature con valori fissi, statistiche casuali solo sulle gemme dell'endgame. |
| 12/2026 | Elementi roguelike: mappa generata, bivi, mutazioni della Corruzione, eventi, 2-3 Istinti piccoli per caccia, un solo tentativo (con il Talismano), intrusi più avanti. |
| 12/2026 | Una sola arma per caccia; 3 armi alla demo, 6 al lancio; stamina generosa; ritmo misto (pesanti impegnano, leggere reattive). |
| 12/2026 | Moneta: lire. Nessuna rete di sicurezza sui drop rari, ma probabilità leggermente più alte di MH. |
| 12/2026 | Endgame: mostri Corrotti, Corruzione 1-20, bestiario, collezione, gemma perfetta, trofei; caccia settimanale dopo il lancio. |
| 12/2026 | Prototipo M1: grafica geometrica disegnata da codice ed effetti sonori sintetizzati (CC0) finché non si decide l'arte. Valori di partenza dello spadone e del Gruvak nelle sezioni 6.1 e 6.3, da tarare giocando. |
| 12/2026 | Vista 3/4 obliqua (stile Isaac/Gungeon) al posto della vista dall'alto pura; scartato l'isometrico stile Hades perché costa molto di più in codice e arte. |
| 12/2026 | Placeholder grafici: dalle forme geometriche agli sprite LPC (cacciatore, Gruvak = "LPC Wild Boar" corazzato, erba, rocce e alberi). Le parti rompibili del Gruvak sono strati separati: elmo del muso e corazza dorsale spariscono quando si rompono. |
| 12/2026 | Il bottino delle parti rotte cade a terra subito (feedback immediato), ma si tiene solo se la caccia riesce. A fine caccia ciò che è rimasto a terra viene raccolto in automatico. |
| 12/2026 | Arma impugnata con fotogrammi già disegnati (spada lunga LPC con animazioni d'attacco "oversize") al posto di una lama disegnata a parte, che sembrava staccata dal personaggio. Catena dei caricati alla Monster Hunter: caricato → Spallata → caricato forte. Solo asset gratuiti. |

## 17. Domande aperte

1. **Arte definitiva:** chi la produce? Opzioni nella sezione 14.
2. **Titolo** del gioco.
3. **Sesta arma:** quale arma originale aggiungere al lancio?
