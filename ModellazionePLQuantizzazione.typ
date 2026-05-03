#set document(title: "Ottimizzazione Hardware-Aware per Reti Neurali", author: "Ricerca Operativa")
#set page(paper: "a4", margin: (x: 2.5cm, y: 2.5cm))
#set text(font: "New Computer Modern", size: 11pt, lang: "it")
#set heading(numbering: "1.")
#set par(justify: true)

// ==========================================
// FRONTESPIZIO
// ==========================================
#align(center)[
  // Intestazione Università
  #text(size: 14pt, weight: "bold", tracking: 1pt)[UNIVERSITÀ DEGLI STUDI DI PADOVA] \
  #v(0.5em)
  #text(size: 12pt)[Dipartimento di Matematica Tullio Levi-Civita] \
  #v(0.5em)
  #text(size: 12pt, style: "italic")[Corso di Ricerca Operativa] \
  
  #v(4cm)
  
  // Titolo Principale
  #text(size: 22pt, weight: "bold", fill: rgb("#1a365d"))[
    Ottimizzazione Hardware-Aware per la Quantizzazione di Reti Neurali
  ] \
  #v(1cm)
  
  // Sottotitolo (Riassume l'essenza matematica del lavoro)
  #text(size: 15pt, fill: rgb("#4a5568"))[
    Modellazione MILP, Analisi della Frontiera di Pareto 
  ] \
  
  #v(2cm)
  
  // Linea decorativa sottile
  #line(length: 60%, stroke: 1.5pt + rgb("#2b6cb0"))
  
  #v(4cm)
]

// Griglia per allineare Studente a sinistra e Professore a destra
#grid(
  columns: (1fr, 1fr),
  align: (left, right),
  [
    #text(weight: "bold", size: 12pt)[Autore:] \
    #text(size: 12pt)[Lorenzo Soligo] 
  ],
  [
    #text(weight: "bold", size: 12pt)[Docente:] \
    #text(size: 12pt)[Prof. Luigi De Giovanni]
  ]
)

#align(center)[
  #v(1fr) // Questo comando spinge dinamicamente la data verso il fondo della pagina
  #text(size: 12pt)[Anno Accademico 2025/2026]
]

// Interruzione di pagina per iniziare il documento vero e proprio
#pagebreak()

= Ambito del Problema
Nel contesto dell'Edge AI e del TinyML, il dispiegamento di reti neurali profonde su dispositivi hardware con risorse limitate (smartphone, microcontrollori IoT) richiede una drastica riduzione dell'impronta computazionale. Questo si ottiene tramite la *quantizzazione*, un processo che riduce la precisione numerica dei pesi e delle attivazioni.

Ridurre la precisione comporta un inevitabile degrado dell'accuratezza e introduce dinamiche architetturali complesse. Formati altamente compressi peggiorano la latenza per le operazioni di unpacking, mentre salti bruschi di precisione tra layer adiacenti causano colli di bottiglia sul bus dati. 

L'obiettivo è determinare il livello di precisione ottimale per ciascun layer minimizzando il degrado complessivo, garantendo il rispetto dei vincoli capacitari, fisici e strutturali.

= Insiemi e Indici
- $L$: Insieme ordinato degli strati della rete neurale, indicizzato da $i in {1, 2, ..., N}$.
- $P$: Insieme dei livelli di precisione disponibili (FP32, FP16, INT8, INT4), indicizzato da $j$.
- $S$: Sottoinsieme di strati critici o ipersensibili all'errore, con $S subset L$.
- $U$: Insieme di coppie incompatibili $(i, j)$ dove il layer $i$ non è supportato dall'hardware alla precisione $j$.

= Parametri
- $M_(i j)$: Memoria occupata dai pesi del layer $i$ al livello $j$ (MB).
- $T_(i j)$: Latenza di inferenza del layer $i$ al livello $j$ (ms).
- $E_(i j)$: Consumo energetico per l'inferenza del layer $i$ alla precisione $j$ (mJ).
- $A_(i j)$: Memoria di lavoro (attivazioni) richiesta dal layer $i$ al livello $j$ (MB).
- $D_(i j)$: Degrado stimato dell'accuratezza assegnando al layer $i$ la precisione $j$.
- $"Lvl"_j$: Valore intero associato al livello di precisione $j$ (es. FP32 = 0, FP16 = 1, INT8 = 2, INT4 = 3).
- $M_"max"$: Budget massimo di memoria globale per i pesi (MB).
- $T_"max"$: Budget massimo di latenza globale tollerata (ms).
- $E_"max"$: Limite massimo di energia per singola inferenza (mJ).
- $"SRAM"_"max"$: Dimensione massima della memoria SRAM per le attivazioni (MB).
- $K_"max"$: Numero massimo di layer configurabili alla precisione più bassa.
- $"Lvl"^S_"max"$: Livello massimo di quantizzazione consentito per i layer critici in $S$.
- $Delta_"max"$: Salto numerico massimo tollerato tra layer consecutivi.

== Schema CSV dei Dataset
Ogni file CSV contiene sia i dati layer-wise sia le soglie globali di scenario. Le colonne-soglia devono avere un valore univoco all'interno del singolo dataset.

#table(
  columns: (2fr, 3fr),
  align: (left, left),
  inset: 6pt,
  stroke: 0.5pt,
  [Colonna CSV], [Ruolo nel modello],
  [Layer], [Identificativo dello strato $i$],
  [Precision], [Formato candidato $j$ (FP32, FP16, INT8, INT4)],
  [Level], [Codifica intera del livello $"Lvl"_j$],
  [Memory_MB], [Parametro $M_(i j)$],
  [Latency_ms], [Parametro $T_(i j)$],
  [Degradation], [Parametro $D_(i j)$],
  [Is_Sensitive], [Flag per appartenenza al sottoinsieme critico $S$],
  [Activation_MB], [Parametro $A_(i j)$ per il vincolo di memoria di picco],
  [IS_COMPATIBLE], [Flag booleano di compatibilita hardware per la coppia $(i,j)$],
  [SRAM_MAX_MB], [Soglia globale $"SRAM"_"max"$],
  [MAX_MEMORY_MB], [Soglia globale $M_"max"$],
  [MAX_LATENCY_MS], [Soglia globale $T_"max"$],
  [LVL_MAX_S], [Soglia globale $"Lvl"^S_"max"$],
  [DELTA_MAX], [Soglia globale $Delta_"max"$],
  [PARETO_LAT_START_MS], [Estremo iniziale della scansione Pareto],
  [PARETO_LAT_END_MS], [Estremo finale della scansione Pareto],
  [PARETO_LAT_STEP_MS], [Passo della scansione Pareto]
)

= Variabili Decisionali
$x_(i j) in {0, 1} quad forall i in L, j in P$
Assume valore 1 se al layer $i$ viene assegnata la precisione $j$, 0 altrimenti.

= Modello Matematico
== Funzione Obiettivo
Minimizzare il degrado totale introdotto dalla quantizzazione:
$min sum_(i in L) sum_(j in P) D_(i j) x_(i j)$

== Vincoli Capacitari e Strutturali
*1. Assegnazione Unica (Multi-Choice Knapsack):*\
#align(center)[$sum_(j in P) x_(i j) = 1 quad forall i in L$]

*2. Budget di Memoria Globale (Pesi):*\
#align(center)[$sum_(i in L) sum_(j in P) M_(i j) x_(i j) <= M_"max"$]

*3. Budget di Latenza:*\
#align(center)[$sum_(i in L) sum_(j in P) T_(i j) x_(i j) <= T_"max"$]

*4. Sensibilità Architetturale:*\
#align(center)[$sum_(j in P) "Lvl"_j x_(i j) <= "Lvl"^S_"max" quad forall i in S$]

*5. Smoothness del Casting:*\
   #align(center)[$sum_(j in P) "Lvl_j" x_{i j} - sum_(j in P) "Lvl_j" x_{(i+1) j} <= Delta_(max) quad forall i in {1, ..., N-1}$]\
   #align(center)[$sum_(j in P) "Lvl_j" x_{(i+1) j} - sum_(j in P) "Lvl_j" x_{i j} <= Delta_(max) quad forall i in {1, ..., N-1}$]\
   _Nota: Questa coppia di vincoli costituisce la linearizzazione del valore assoluto._

*6. Memoria di Lavoro di Picco (SRAM bottleneck):*\
 #align(center)[$sum_(k in P) A_((i-1) k) x_((i-1) k) + sum_(j in P) (M_(i j) + A_(i j)) x_(i j) <= "SRAM"_"max" quad forall i in {2, ..., N}$]

*7. Incompatibilità Hardware:*\
 #align(center)[$x_(i j) = 0 quad forall (i, j) in U$]

#pagebreak()

= Relazione Tecnica: Ottimizzazione e Analisi dei Risultati

=== Analisi dell'Interazione tra i Vincoli 1 e 4
L'interazione tra l'Assegnazione Unica e la Soglia di Sensibilità agisce come un **filtraggio dinamico**. Poiché il vincolo (1) impone che per ogni layer venga attivata una sola variabile $x_{i j}$, il vincolo (4) non è ridondante, ma seleziona il sottoinsieme ammissibile di precisioni per i layer critici. Se $"Lvl"^S_"max" = 1$, le precisioni con $"Lvl" > 1$ per i layer in $S$ sono rese inammissibili dal modello, mentre rimangono disponibili per il resto della rete, giustificando la loro presenza nel dataset globale.
\ Inoltre è comunque presente un dataset esemplificativo in cui è ammesso come livello di precisione massimo $"Lvl"^S_"max"$ = 2, al fine di mostrare come il modello gestisce dinamicamente la soglia di sensibilità e come le stesse variabili diventino ammissibili e potenzialmente selezionate. 
=== Nota sulla Linearizzazione del Vincolo di Smoothness
La condizione $|"Lvl"_"curr" - "Lvl"_"next"| <= Delta_"max"$ è stata linearizzata sdoppiandola in due vincoli (Vincolo 5). Questa è una tecnica standard della Ricerca Operativa per mantenere la natura lineare del problema (MILP), evitando la non-convessità del valore assoluto e garantendo la convergenza del solver.

=== Gestione Dinamica dei Parametri
Il codice Python non contiene parametri numerici cablati nel sorgente. Tutte le soglie operative — $M_"max"$, $T_"max"$, $"Lvl"^S_"max"$, $Delta_"max"$, $"SRAM"_"max"$ e gli estremi del ciclo Pareto — sono trattate come dati di istanza letti dal CSV tramite `get_unique_threshold()`. Questo approccio permette di testare scenari hardware differenti (es. Edge vs Smartphone) senza modificare il motore di ottimizzazione, garantendo la riproducibilità e la flessibilità del sistema.


== Nota Metodologica sui Dataset
I profili topologici e prestazionali utilizzati per la validazione del modello matematico (es. ResNet, MobileNet, TinyBERT, YOLO-Micro) sono basati su dataset sintetici appositamente generati per questo studio. L'estrazione esatta dell'impronta di memoria e della latenza per singolo layer su hardware reale richiederebbe l'impiego di framework di _low-level profiling_ (come NVIDIA TensorRT o Apache TVM), che esulano dagli scopi strettamente matematici di questo progetto di Ricerca Operativa. Il materiale si è quindi basato su 

Tuttavia, i parametri sintetizzati nei file `dataset_mobilenet.csv`, `dataset_resnet.csv`, `dataset_efficientnet.csv`, `dataset_tinybert.csv` e `dataset_yolo_micro.csv` non sono casuali, ma sono stati calibrati per riflettere fedelmente le dinamiche empiriche consolidate nella letteratura di riferimento:

- *Dinamiche di Latenza e Memoria (SRAM):* I valori riflettono i trade-off misurati dallo standard industriale _MLPerf Tiny Benchmark_, inclusa la scalabilità della memoria al variare della precisione e l'overhead non lineare della latenza dovuto alle operazioni di _unpacking_ nei formati sub-byte (INT4).
- *Sensibilità dei Layer Convoluzionali:* L'ipersensibilità dei layer iniziali e finali (come modellato nei profili ResNet ed EfficientNet) si basa sui risultati di sensibilità architetturale documentati da _ZeroQ_ e _HAQ_.
- *Colli di Bottiglia nei Transformer:* Le dinamiche modellate per TinyBERT replicano gli studi specifici di _Q-BERT_, i quali dimostrano come i meccanismi di Attention amplifichino gli errori di arrotondamento (rendendo necessaria una precisione FP16), permettendo al contempo un'aggressiva quantizzazione a INT8/INT4 sui più pesanti blocchi Feed-Forward.

L'utilizzo di questi scenari controllati ma fisicamente verosimili permette di stressare appieno i vincoli del MILP e validare il comportamento del solver. Nel codice esecutivo, tutte le soglie operative ($M_"max"$, $T_"max"$, $"Lvl"^S_"max"$, $Delta_"max"$ e gli estremi del ciclo Pareto) sono lette direttamente dai file CSV. Mantenendo rigorosamente separati il modello matematico e l'istanza dei dati, il sistema preserva intatta la sua generalità.

== Infrastruttura Software 
L'infrastruttura software è stata sviluppata in Python, separando la gestione dati (`pandas`) dal motore di ottimizzazione (`gurobipy`). Questo permette al MILP di adattarsi dinamicamente a qualsiasi topologia di rete (CNN, Transformer).\
Inoltre sono state utilizzate le librerie `matplotlib` e `seaborn` per la visualizzazione dei risultati, con particolare attenzione alla chiarezza e alla comunicazione efficace dei trade-off.

== Comportamento Adattivo sui Dataset
L'esecuzione del modello su architetture diverse ha dimostrato la flessibilità del sistema. Ogni dataset è progettato per stressare un sottoinsieme specifico di vincoli, rendendo osservabili dinamiche distinte del solver.

- *Dataset MobileNet:* Il dataset modella un'architettura MobileNet composta da 5 layer sequenziali: uno strato di convoluzione iniziale (`conv_stem`), due blocchi Depthwise Separable (`dw_block1`, `dw_block2`), un blocco Pointwise (`pw_block1`) e uno strato di classificazione (`classifier`). I layer `conv_stem` e `classifier` sono contrassegnati come sensibili ($S = {"conv\_stem", "classifier"}$), in quanto gestiscono rispettivamente l'estrazione delle feature primarie dal segnale grezzo e la proiezione finale nello spazio delle classi — le due interfacce architetturali più critiche per la qualità dell'inferenza. 
 Il parametro $"Lvl"^S_"max" = 1$ vincola questi layer a non scendere sotto FP16. La baseline FP32 occupa 65 MB con una latenza di 24.5 ms, entrambe superiori ai rispettivi budget ($M_"max" = 50$ MB, $T_"max" = 20$ ms). Questa violazione del limite di latenza costringe il solver ad adottare strategie di compressione per rientrare nei parametri massimi. In particolare, la compressione viene applicata solo al layer più voluminoso (pw_block1). L'interazione tra V4 e V5 è pertanto il meccanismo dominante in questo scenario: il vincolo di sensibilità tende a ridurre la sensibilità in modo molto limitato portando a precisioni nel complesso elevate, risparmiando però 11 MB di memoria rispetto alla baseline.

#figure(
 image("./src/img/mobile.png", width: 85%),
  caption: [Impronta di Memoria: Baseline uniforme (FP32) a confronto con l'allocazione ottima Mixed-Precision per MobileNet.]
)

- *Dataset TinyBERT:* Il dataset modella un'architettura Transformer compatta composta da 6 layer: uno strato di embedding (`embed_in`), due blocchi di Self-Attention (`attn_layer1`, `attn_layer2`), due blocchi Feed-Forward (`ffn_layer1`, `ffn_layer2`) e una testa di classificazione linguistica (`lm_head`). I layer di Attention e i due estremi sono contrassegnati come sensibili (S = {`embed_in`, `attn_layer1`, `attn_layer2`, `lm_head`}), con $"Lvl"^S_"max" = 1$: i meccanismi di attenzione sono notoriamente ipersensibili alla riduzione di precisione, poiché amplificano gli errori di arrotondamento attraverso le operazioni di softmax e prodotto scalare. La baseline FP32 occupa 220 MB, ben oltre il budget di 130 MB, rendendo la compressione non opzionale ma strutturalmente necessaria. Il solver riconosce la gerarchia interna della rete: preserva i blocchi di Attention a FP16 (il massimo consentito da V4) e comprime massicciamente i blocchi Feed-Forward — i cui pesi occupano 60 MB ciascuno in FP32 — fino a INT8 o INT4, dove il degrado rimane tollerabile. La soluzione ottima emerge da un'interazione a tre vie tra V2, V3 e V4: il budget di memoria obbliga la compressione, V4 la dirige verso i blocchi FFN, e V3 ne limita la profondità impedendo INT4 esteso a causa dell'overhead di latenza da unpacking.

#figure(
 image("./src/img/tinybert.png", width: 85%),
  caption: [Impronta di Memoria: Baseline uniforme (FP32) a confronto con l'allocazione ottima Mixed-Precision per TinyBERT.]
)

- *Dataset YOLO-Micro:* Il dataset modella un'architettura YOLO-Micro per object detection composta da 6 layer: uno strato convolutivo iniziale (`conv_stem`), due blocchi di estrazione feature (`backbone_1`, `backbone_2`), un blocco di fusione multi-scala (`neck_fpn`) e due teste di predizione (`head_bbox`, `head_class`). I tre layer agli estremi della pipeline sono contrassegnati come sensibili (S = {`conv_stem`, `head_bbox`, `head_class`}), con $"Lvl"^S_"max" = 1$: la qualità del segnale in ingresso e la precisione delle predizioni finali di bounding box e classificazione sono determinanti per le metriche di detection (mAP). Il parametro $Delta_"max" = 1$ è il vincolo architetturale dominante in questo scenario. Poiché `conv_stem` e le due teste di predizione sono bloccate a FP16 (lvl = 1) da V4, i vincoli di smoothness V5 impongono che i layer adiacenti — `backbone_1` e `neck_fpn` — non possano scendere sotto INT8 (lvl = 2, con salto massimo di 1). Il solver è quindi costretto a sfumare gradualmente la precisione lungo il backbone, generando una configurazione ottima «a clessidra»: precisioni elevate agli estremi e compressione concentrata nei blocchi centrali dove la tolleranza al degrado è maggiore e i pesi più voluminosi (backbone_2 occupa 25 MB in FP32).

#figure(
 image("./src/img/yolo.png", width: 85%),
  caption: [Impronta di Memoria: Baseline uniforme (FP32) a confronto con l'allocazione ottima Mixed-Precision per YOLO-Micro.]
)

- *Dataset EfficientNet-Lite:* Il dataset modella un'architettura ispirata a EfficientNet-Lite composta da 8 layer sequenziali: uno strato di ingresso (`stem`), cinque blocchi Mobile Inverted Residual (`mb_block1`–`mb_block5`), un blocco Squeeze-and-Excitation (`se_block`) e uno strato di classificazione (`head`). I layer `stem` e `head` sono contrassegnati come sensibili ($S = {"stem", "head"}$), in quanto rappresentano rispettivamente il punto di ingresso del segnale grezzo e l'interfaccia di decisione finale. Questo scenario è costruito appositamente per dimostrare che il vincolo V4 con $"Lvl"^S_"max" = 2$ non è mai trivialmente inattivo. Il budget di memoria ($M_"max" = 42$ MB) è calibrato in modo che mantenere i layer sensibili a FP16 — pur ammissibile per V4, poiché lvl $= 1 \leq 2$ — renderebbe impossibile rispettare il vincolo di memoria globale insieme ai layer centrali. Il solver è quindi razionalmente spinto a selezionare INT8 (lvl $= 2$) per `stem` e `head`, collocandosi esattamente al limite della soglia di sensibilità e dimostrando che il vincolo V4 è binding. Le righe INT4 per i layer sensibili rimangono presenti nel dataset perché $"Lvl"^S_"max"$ è un parametro dell'istanza, non una costante del modello: in uno scenario con soglia meno restrittiva ($"Lvl"^S_"max" = 3$), quelle stesse righe diventerebbero ammissibili e potenzialmente selezionate. Il parametro $Delta_"max" = 2$ consente transizioni di due livelli tra layer adiacenti, permettendo la configurazione a «gradiente» che emerge nella soluzione ottima: INT8 uniforme sui blocchi centrali, con `se_block` che risale a FP16 grazie al suo basso costo di memoria e al degrado contenuto. Il vincolo V5 rimane comunque non banale: impedisce salti diretti da INT8 a FP32, garantendo la coerenza del flusso dati sul bus.

#figure(
  image("./src/img/efficient.png", width: 85%),
  caption: [Impronta di Memoria: Baseline uniforme (FP32) a confronto con l'allocazione ottima Mixed-Precision per EfficientNet-Lite.]
)

- *Dataset ResNet (Inammissibilità):* Il dataset modella un'architettura ResNet composta da 5 layer: uno strato convolutivo di ingresso (`conv1_in`), tre blocchi residui di dimensioni crescenti (`res_block1`, `res_block2`, `res_block3`) e uno strato fully-connected di classificazione (`fc_out`). I layer `conv1_in` e `fc_out` sono contrassegnati come sensibili (S = {`conv1_in`, `fc_out`}), con $"Lvl"^S_"max" = 1$: il layer di ingresso determina la qualità delle rappresentazioni lungo tutta la rete, mentre il fully-connected finale è direttamente responsabile della probabilità assegnata a ciascuna classe. Questo scenario è progettato per evidenziare l'_Inammissibilità Matematica_ con budget $T_"max" = 25$ ms. Il conflitto non coinvolge la memoria, bensì la latenza: V4 forza `conv1_in` e `fc_out` a non poter scendere sotto FP16 (lvl $= 1$), escludendo INT8 che sarebbe il formato più veloce. La latenza minima strutturalmente raggiungibile rispettando V4 è quindi: `conv1_in` a FP16 (4.5 ms) + `res_block1` a INT8 (4.5 ms) + `res_block2` a INT8 (6.5 ms) + `res_block3` a INT8 (8.0 ms) + `fc_out` a FP16 (2.8 ms) $= 26.3$ ms, superiore al budget di 25 ms. Non esiste alcuna configurazione che soddisfi simultaneamente V3 e V4. Questo è certificato formalmente dall'IIS (Irreducible Inconsistent Subsystem) prodotto da Gurobi, che isola esattamente i vincoli in conflitto: i cinque vincoli di assegnazione unica (V1), il vincolo di latenza (V3) e i due vincoli di sensibilità (V4) per `conv1_in` e `fc_out`. Il vincolo di memoria non compare nell'IIS, confermando che esso non partecipa al conflitto. Il solver (che grazie alla regola di Bland evita cicli stazionari durante la Fase I del Simplesso e conclude la ricerca in tempo finito) termina dichiarando l'inammissibilità, e l'IIS dimostra matematicamente che la rete non può operare entro il budget di latenza imposto finché i layer sensibili rimangono vincolati a FP16.

== La Frontiera di Pareto: Analisi del Trade-off
Oltre alla singola soluzione, l'algoritmo restringe iterativamente il budget di latenza per tracciare la *Frontiera di Pareto* su architettura TinyBERT. L'analisi rivela l'andamento del trade-off:

+ *Zona Relaxed (30 ms):* Degrado minimo (2.8). Il solver utilizza formati ad alta precisione.
+ *Punto di Flesso (Elbow Point a 28 ms):* Il grafico mostra un salto brutale tra 28 ms e 27 ms, dove il degrado passa improvvisamente da 3.1 a 4.2. Per limare un singolo millisecondo, il solver è costretto a un _downgrade_ massiccio su blocchi centrali FFN. La configurazione a 28 ms emerge empiricamente come il compromesso ingegneristico ottimale.
+ *Plateau e Muro Fisico:* Tra i 27 ms e i 26 ms la linea è orizzontale, indicando che la configurazione non muta. Sotto i 25 ms, il solver restituisce lo stato _Infeasible_: i vincoli architetturali impediscono l'operatività, sancendo il limite fisico dell'hardware.

#figure(
  image("./src/img/pareto.png", width: 85%),
  caption: [Frontiera di Pareto: Trade-off tra il budget di latenza consentito e il degrado dell'accuratezza.]
)

== Analisi dell'Implementazione in Gurobipy
La traduzione del modello matematico in codice Python tramite la libreria `gurobipy` presenta alcuni passaggi implementativi di particolare interesse, in cui la teoria della Ricerca Operativa si fonde con l'ingegneria del software.

*1. Vettorizzazione della Funzione Obiettivo*\
Invece di iterare manualmente su tutti i layer e le precisioni, l'implementazione sfrutta l'integrazione tra `pandas` e `gurobipy` tramite il metodo `.prod()`:
```python
deg_dict = df['Degradation'].to_dict()
model.setObjective(x.prod(deg_dict), GRB.MINIMIZE)
```
Questo esegue un prodotto scalare vettorizzato, ottimizzando la costruzione della matrice sparsa interna del solver e accelerando la fase di presolve.

*2. Lettura Dinamica dei Parametri di Soglia*\
Tutte le soglie operative sono lette dal CSV tramite `get_unique_threshold()`, che verifica anche la coerenza interna del dataset (valore univoco per colonna). Nessun parametro numerico è cablato nel sorgente:
```python
MAX_MEMORY_MB  = get_unique_threshold(df, 'MAX_MEMORY_MB',  float)
MAX_LATENCY_MS = get_unique_threshold(df, 'MAX_LATENCY_MS', float)
LVL_MAX_S      = get_unique_threshold(df, 'LVL_MAX_S',      int)
DELTA_MAX      = get_unique_threshold(df, 'DELTA_MAX',       int)
SRAM_MAX_MB    = get_unique_threshold(df, 'SRAM_MAX_MB',     float)
```

*3. Vincolo V4: relazione con V1 e struttura del dataset*\
Il sottoinsieme $S$ viene filtrato dinamicamente dal flag `Is_Sensitive` nel CSV e V4 viene aggiunto esclusivamente per quei layer:
```python
lvl_dict = df['Level'].to_dict()
sensitive_layers = df[df['Is_Sensitive']].index.get_level_values('Layer').unique()
for i in sensitive_layers:
    model.addConstr(
        gp.quicksum(lvl_dict[i, j] * x[i, j] for j in precisions) <= LVL_MAX_S,
        name=f"Sens_{i}"
    )
```
Vale la pena osservare l'interazione algebrica tra V1 e V4. Poiché $x_(i j) in {0,1}$ e V1 impone $sum_j x_(i j) = 1$, al più una variabile per layer può essere pari a 1. Di conseguenza, per ogni $i in S$ e ogni $j^*$ con $"Lvl"_(j^*) > "Lvl"^S_"max"$, assegnare $x_(i j^*) = 1$ renderebbe il membro sinistro di V4 uguale a $"Lvl"_(j^*)$, violando il vincolo. La combinazione V1 + V4 esclude quindi implicitamente dall'ottimo tutte le coppie $(i, j)$ con $i in S$ e $"Lvl"_j > "Lvl"^S_"max"$.

Questo non è un difetto del modello né una ridondanza nel dataset: è una conseguenza attesa e corretta della struttura MILP. Le righe INT8 e INT4 per i layer sensibili esistono nel CSV perché $"Lvl"^S_"max"$ è un *parametro dell'istanza*, non una costante del modello. Con $"Lvl"^S_"max" = 2$ — come nel dataset `efficientnet` costruito a scopo dimostrativo — le stesse variabili diventano ammissibili e vengono effettivamente selezionate dal solver per garantire l'ammissibilità del problema. Rimuoverle dal CSV renderebbe il dataset inutilizzabile per qualsiasi scenario con soglia meno restrittiva. Gurobi gestisce correttamente questa struttura durante il presolve, eliminando in autonomia le variabili implicitamente fissate prima di avviare il Branch & Bound.

*4. Linearizzazione del Valore Assoluto (Vincoli di Smoothness)*\
Per limitare il salto di precisione $|"Lvl"_"curr" - "Lvl"_"next"| <= Delta_"max"$, la disuguaglianza con valore assoluto — non lineare e non ammissibile in un MILP — viene sdoppiata nelle due disequazioni speculari equivalenti:
```python
model.addConstr(lvl_curr - lvl_next <= DELTA_MAX, name=f"Smooth_Pos_{l_curr}")
model.addConstr(lvl_next - lvl_curr <= DELTA_MAX, name=f"Smooth_Neg_{l_curr}")
```
I due vincoli non sono ridondanti tra loro: omettere il secondo consentirebbe transizioni asimmetriche (es. INT4 $->$ FP32 in un salto unico) che il primo non esclude. Ciò garantisce che lo spazio delle soluzioni rimanga un politopo convesso, requisito per preservare la natura MILP del problema.

*5. Implementazione del Metodo Epsilon-Vincolo (Frontiera di Pareto)*\
Per tracciare la Frontiera di Pareto, il codice implementa il *Metodo Epsilon-Vincolo*. La funzione obiettivo rimane focalizzata sulla minimizzazione del degrado, mentre la latenza viene trattata come un vincolo capacitario progressivamente ristretto. Tutti i parametri del ciclo sono letti dal CSV:
```python
PARETO_LAT_START_MS = get_unique_threshold(df, 'PARETO_LAT_START_MS', float)
PARETO_LAT_END_MS   = get_unique_threshold(df, 'PARETO_LAT_END_MS',   float)
PARETO_LAT_STEP_MS  = get_unique_threshold(df, 'PARETO_LAT_STEP_MS',  float)

for latenza_target in np.arange(PARETO_LAT_START_MS,
                                 PARETO_LAT_END_MS,
                                 PARETO_LAT_STEP_MS):
    model.addConstr(x.prod(lat_dict) <= latenza_target)
```
Questo approccio «a spazzata» (sweeping) mappa in modo esatto i trade-off ottimi, garantendo di catturare il Punto di Flesso reale senza dover assegnare pesi arbitrari ai due obiettivi.

*6. Gestione Logica dell'Inammissibilità e Stabilità*\
Il ciclo iterativo si auto-regola sfruttando lo stato del motore matematico come condizione di terminazione:
```python
elif model.status == GRB.INFEASIBLE:
    break  # Muro Fisico raggiunto
```
Quando il vincolo di latenza scende sotto il limite fisico strutturale (dettato da $"Lvl"^S_"max"$ e $Delta_"max"$), lo spazio delle soluzioni si svuota. Il solver dichiara l'inammissibilità e interrompe il ciclo in modo pulito. Anche in questi scenari iterativi stressanti, in cui il politopo viene progressivamente schiacciato generando vertici sempre più degeneri, l'impiego della regola di Bland per la scelta dei pivot assicura la stabilità algoritmica, garantendo che il solver identifichi l'inammissibilità in tempo finito senza mai andare in stallo.

#pagebreak()


== Riferimenti Bibliografici

#set text(size: 10pt)
#set list(marker: ([1], [2], [3], [4]))

- K. Wang, Z. Liu, Y. Lin, J. Lin, and S. Han, #link("https://openaccess.thecvf.com/content_CVPR_2019/papers/Wang_HAQ_Hardware-Aware_Automated_Quantization_With_Mixed_Precision_CVPR_2019_paper.pdf")[
  *"HAQ: Hardware-Aware Automated Quantization with Mixed Precision"*
]
, in IEEE Conference on Computer Vision and Pattern Recognition (CVPR), 2019. \
  _Giustifica V1, V3, V4: dimostra l'efficacia dell'approccio mixed-precision basato sul feedback hardware rispetto all'approccio uniforme._

- J. Lin et al., #link("https://proceedings.neurips.cc/paper/2021/file/1371bccec2447b5aa6d96d2a540fb401-Paper.pdf")[*"MCUNetV2: Memory-Efficient Patch-based Inference for Tiny Deep Learning"*], in Advances in Neural Information Processing Systems (NeurIPS), 2021. \
  _Giustifica V7: formalizza il grave problema del limite della SRAM (spesso < 512kB) causato dai picchi di attivazione dei layer iniziali._

- A. R. et al., #link("https://ieeexplore.ieee.org/stamp/stamp.jsp?tp=&arnumber=10988610")[*"POQ: is there a Pareto-Optimal Quantization strategy for Deep Neural Networks?"*], IEEE Xplore, 2024. \
  _Giustifica V3, V4: analizza rigorosamente i trade-off della quantizzazione per ottimizzare energia e latenza rispetto alla perdita di accuratezza._

- Y. et al., #link("https://arxiv.org/pdf/2601.14549")[*"QMC: Efficient SLM Edge Inference via Outlier-Aware Quantization and Emergent Memories Co-Design"*], arXiv preprint, 2026. \
  _Giustifica V7 e colli di bottiglia: discute la contesa della banda e la necessità di adattare i formati dei dati alla scarsa densità delle memorie veloci._

- C. Banbury et al., #link("https://arxiv.org/abs/2106.07597")[*"MLPerf Tiny Benchmark"*], in NeurIPS Datasets and Benchmarks Track, 2021. \
  _Giustifica i range realistici per le soglie di latenza, memoria e picchi di SRAM su microcontrollori._

- S. Shen et al., #link("https://arxiv.org/abs/1909.05840")[*"Q-BERT: Hessian Based Ultra Low Precision Quantization of BERT"*], in AAAI, 2020. \
  _Fornisce la base empirica per i vincoli di ipersensibilità applicati ai layer di Attention nei modelli Transformer._

- Z. Dong et al., #link("https://arxiv.org/abs/1911.03852")[*"HAWQ-V2: Hessian Aware trace-Weighted Quantization of Neural Networks"*] o Yao et al. con _ZeroQ_, 2020. \
  _Costituisce il riferimento teorico per l'assegnazione mista dei livelli di precisione e la profilazione del degrado layer-wise in architetture CNN._