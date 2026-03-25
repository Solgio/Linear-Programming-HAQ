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

= Variabili Decisionali
$x_(i j) in {0, 1} quad forall i in L, j in P$
Assume valore 1 se al layer $i$ viene assegnata la precisione $j$, 0 altrimenti.

= Modello Matematico
== Funzione Obiettivo
Minimizzare il degrado totale introdotto dalla quantizzazione:
$min sum_(i in L) sum_(j in P) D_(i j) x_(i j)$

== Vincoli Capacitari e Strutturali
*1. Assegnazione Unica (Multi-Choice Knapsack):*
$sum_(j in P) x_(i j) = 1 quad forall i in L$

*2. Budget di Memoria Globale (Pesi):*
$sum_(i in L) sum_(j in P) M_(i j) x_(i j) <= M_"max"$

*3. Budget di Latenza:*
$sum_(i in L) sum_(j in P) T_(i j) x_(i j) <= T_"max"$

*4. Sensibilità Architetturale:*
$sum_(j in P) "Lvl"_j x_(i j) <= "Lvl"^S_"max" quad forall i in S$

*5. Smoothness del Casting:*
$sum_(j in P) "Lvl"_j x_(i j) - sum_(j in P) "Lvl"_j x_((i+1) j) <= Delta_"max" quad forall i in {1, ..., N-1} $
$sum_(j in P) "Lvl"_j x_((i+1) j) - sum_(j in P) "Lvl"_j x_(i j) <= Delta_"max" quad forall i in {1, ..., N-1} $

*6. Memoria di Lavoro di Picco (SRAM bottleneck):*
$A_((i-1) k) x_((i-1) k) + M_(i j) x_(i j) + A_(i j) x_(i j) <= "SRAM"_"max" quad forall i in L, forall k,j in P$

*7. Incompatibilità Hardware:*
$x_(i j) = 0 quad forall (i, j) in U$

#pagebreak()

= Relazione Tecnica: Ottimizzazione e Analisi dei Risultati

== Nota Metodologica sui Dataset
I profili topologici e prestazionali utilizzati per la validazione del modello matematico (es. ResNet, MobileNet, TinyBERT, YOLO-Micro) sono basati su dataset sintetici appositamente generati per questo studio. L'estrazione esatta dell'impronta di memoria e della latenza per singolo layer su hardware reale richiederebbe l'impiego di framework di _low-level profiling_ (come NVIDIA TensorRT o Apache TVM), che esulano dagli scopi strettamente matematici di questo progetto di Ricerca Operativa. 

Tuttavia, i parametri sintetizzati riflettono fedelmente le dinamiche empiriche note in letteratura: la scalabilità della memoria al variare della precisione, l'overhead non lineare della latenza dovuto alle operazioni di _unpacking_, e la marcata ipersensibilità al degrado di specifici layer architetturali (come l'Attention nei Transformer o i Classifier nelle CNN). L'utilizzo di questi scenari controllati permette di stressare appieno i vincoli del MILP e validare il comportamento del solver in un ambiente matematicamente coerente e verosimile.

== Infrastruttura Software 
L'infrastruttura software è stata sviluppata in Python, separando la gestione dati (`pandas`) dal motore di ottimizzazione (`gurobipy`). Questo permette al MILP di adattarsi dinamicamente a qualsiasi topologia di rete (CNN, Transformer).\
Inoltre sono state utilizzate le librerie `matplotlib` e `seaborn` per la visualizzazione dei risultati, con particolare attenzione alla chiarezza e alla comunicazione efficace dei trade-off.

== Calibrazione dei Parametri: Giustificazione Fisica e Architetturale
I valori assegnati ai parametri del modello non sono puramente speculativi, ma derivano da precise restrizioni hardware e peculiarità proprie del Machine Learning:

- *Budget Hardware ($M_"max"$, $T_"max"$):* I limiti di memoria e latenza sono stati calibrati per simulare profili di dispositivi Edge reali. Ad esempio, un limite $M_"max" = 60.0$ MB riflette le capacità di un microcontrollore IoT di fascia alta (es. serie STM32H7), mentre l'innalzamento a $130.0$ MB simula un coprocessore neurale (NPU) per smartphone. Impostare budget così aderenti alla realtà fisica restringe notevolmente lo spazio ammissibile, aumentando il rischio di degenerazione dei vertici del politopo. In questo contesto, l'applicazione rigorosa della regola di Bland si dimostra fondamentale per guidare il Simplesso fuori da eventuali stalli algoritmici.

- *Soglia di Sensibilità ($"Lvl"^S_"max" = 1$):* La scelta di limitare la compressione dei layer critici (come l'Attention nei Transformer o i Classifier Head nelle CNN) al livello 1 (FP16) poggia su basi empiriche ben documentate in letteratura. Formati interi (INT8/INT4) distruggono i gradienti e la rappresentazione delle distribuzioni non uniformi tipiche di questi strati, causando un fenomeno noto come _catastrophic forgetting_. Il vincolo garantisce che il "cervello" logico della rete rimanga matematicamente intatto.

- *Smoothness del Casting ($Delta_"max" = 1$):* Nelle architetture hardware reali, passare i dati da un layer a virgola mobile (FP32) direttamente a uno a 4-bit (INT4) richiede complesse operazioni di _bit-shifting_ e riallineamento dei buffer nella SRAM, che causano stalli nella pipeline della CPU (pipeline stall). Imporre un delta massimo pari a 1 costringe il solver a creare "rampe di discesa" graduali (es. FP16 $->$ INT8 $->$ INT4), ottimizzando l'uso del bus dati.

== Comportamento Adattivo sui Dataset
L'esecuzione del modello su architetture diverse ha dimostrato la flessibilità del sistema:
- *Dataset ResNet (Inammissibilità):* Rete "pesante" che ha evidenziato l'_Inammissibilità Matematica_ per budget standard (es. $M_"max" = 60.0$ MB). L'analisi matematica rivela che i soli layer sensibili bloccati in FP16 dal vincolo $"Lvl"^S_"max"$ (`conv1_in` e `fc_out`) saturano oltre la metà del budget (32.5 MB). Anche comprimendo al massimo livello ammissibile (INT4) i restanti blocchi residui (30.62 MB), il fabbisogno minimo assoluto si attesta a 63.12 MB, violando palesemente la capacità massima. Non possedendo uno spazio delle soluzioni ammissibili, l'algoritmo (che grazie alla regola di Bland evita cicli stazionari durante la Fase I del Simplesso e conclude la ricerca in tempo finito) ha richiesto l'uso della funzione IIS (Irreducible Inconsistent Subsystem) di Gurobi. Questo strumento ha permesso di isolare e certificare formalmente il conflitto logico tra i vincoli di memoria e di sensibilità architetturale, dimostrando matematicamente la necessità di un upgrade hardware per questa specifica rete.
- *Dataset MobileNet:* Nativamente compressa, la rete mostra alta sensibilità. Il solver adotta strategie conservative (FP16/INT8) per evitare crolli di accuratezza.
#figure(
 image("./src/img/mobile.png", width: 85%),
  caption: [Impronta di Memoria: Baseline uniforme (FP32) a confronto con l'allocazione ottima Mixed-Precision.]
)
- *Dataset TinyBERT:* Il solver riconosce le gerarchie interne, preservando ad alta precisione l'Attention e comprimendo massicciamente i blocchi Feed-Forward (FFN).

#figure(
 image("./src/img/tinybert.png", width: 85%),
  caption: [Impronta di Memoria: Baseline uniforme (FP32) a confronto con l'allocazione ottima Mixed-Precision.]
)
- *Dataset YOLO-Micro (Ammissibile):* Ha evidenziato la dinamica del parametro di smoothness ($Delta_"max"$). Per mantenere Stem e Head ad alta precisione, il solver sfuma gradualmente la precisione lungo il Backbone, creando una configurazione ottima "a clessidra".

#figure(
 image("./src/img/yolo.png", width: 85%),
  caption: [Impronta di Memoria: Baseline uniforme (FP32) a confronto con l'allocazione ottima Mixed-Precision.]
)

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

*2. Gestione Dinamica dei Sottoinsiemi (Layer Sensibili)*\
Il codice evita costanti _hardcoded_ filtrando dinamicamente il sottoinsieme $S$ dei layer critici dal dataset:
```python
sensitive_layers = df[df['Is_Sensitive']].index.get_level_values('Layer').unique()
for i in sensitive_layers:
    model.addConstr(gp.quicksum(lvl_dict[i, j] * x[i, j] for j in precisions) <= LVL_MAX_S)
```
Questo mantiene il modello generalizzabile a qualsiasi architettura in input.

*3. Linearizzazione del Valore Assoluto (Vincoli di Smoothness)*\
Per limitare il salto di precisione $|"Lvl"_"curr" - "Lvl_""next"| <= Delta_"max"$, la disuguaglianza non-lineare è stata sdoppiata in due vincoli speculari:
```python
model.addConstr(lvl_curr - lvl_next <= DELTA_MAX, name=f"Smooth_Pos_{l_curr}")
model.addConstr(lvl_next - lvl_curr <= DELTA_MAX, name=f"Smooth_Neg_{l_curr}")
```
Ciò garantisce che lo spazio delle soluzioni rimanga un politopo convesso, requisito per preservare la natura MILP del problema.

*4. Implementazione del Metodo Epsilon-Vincolo (Frontiera di Pareto)*\
Per tracciare la Frontiera di Pareto, il codice non risolve un problema multi-obiettivo combinato, ma implementa elegantemente il *Metodo Epsilon-Vincolo*. La funzione obiettivo rimane rigidamente focalizzata su una singola metrica (minimizzare il degrado dell'accuratezza), mentre l'altro parametro in competizione (la latenza) viene trattato come un vincolo capacitario che viene progressivamente ristretto (da 30 ms a scendere) tramite un ciclo iterativo:
```python
for latenza_target in np.arange(30.0, 10.0, -1.0):
    # ... iterazione del modello ...
    model.addConstr(x.prod(lat_dict) <= latenza_target)
```
Questo approccio "a spazzata" (sweeping) mappa in modo esatto i trade-off ottimi, garantendo di catturare il Punto di Flesso (Elbow Point) reale senza dover assegnare pesi arbitrari e soggettivi ai due obiettivi.

*5. Gestione Logica dell'Inammissibilità e Stabilità*\
Il ciclo iterativo è progettato per auto-regolarsi. Invece di richiedere un limite inferiore noto a priori o calcolato manualmente, sfrutta lo stato del motore matematico di Gurobi come condizione di terminazione (`break`):
```python
elif model.status == GRB.INFEASIBLE:
    break # Muro Fisico raggiunto
```
Quando il vincolo di latenza scende sotto il limite fisico strutturale del dispositivo (dettato dalle restrizioni $"Lvl"^S_"max"$ e $Delta_"max"$), lo spazio delle soluzioni si svuota. Il solver dichiara l'inammissibilità e interrompe il ciclo in modo pulito. Anche in questi scenari iterativi stressanti, in cui il politopo viene progressivamente schiacciato generando vertici sempre più degeneri, l'impiego della regola di Bland per la scelta dei pivot assicura la stabilità algoritmica, garantendo che il solver identifichi l'inammissibilità in tempo finito senza mai andare in stallo.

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

- A. R. et al., #link("https://ieeexplore.ieee.org/stamp/stamp.jsp?tp=&arnumber=10988610")["POQ: is there a Pareto-Optimal Quantization strategy for Deep Neural Networks?"], IEEE Xplore, 2024. \
  _Giustifica V3, V4: analizza rigorosamente i trade-off della quantizzazione per ottimizzare energia e latenza rispetto alla perdita di accuratezza._

- Y. et al., #link("https://arxiv.org/pdf/2601.14549")[*"QMC: Efficient SLM Edge Inference via Outlier-Aware Quantization and Emergent Memories Co-Design"*], arXiv preprint, 2026. \
  _Giustifica V7 e colli di bottiglia: discute la contesa della banda e la necessità di adattare i formati dei dati alla scarsa densità delle memorie veloci._