#set document(title: "Modello di Quantizzazione Hardware-Aware", author: "Ricerca Operativa")
#set page(paper: "a4", margin: (x: 2.5cm, y: 2.5cm))
#set text(font: "New Computer Modern", size: 11pt, lang: "it")
#set heading(numbering: "1.")
#set par(justify: true)

#align(center)[
  #text(size: 16pt, weight: "bold")[Modellazione Matematica per la Quantizzazione Hardware-Aware di Reti Neurali] \
  #v(1em)
  #text(size: 12pt)[Soligo Lorenzo, Corso di Laurea in Informatica, Università degli Studi di Padova]
  #v(1em)
]

= Ambito del Problema
Nel contesto dell'Edge AI e del TinyML, il dispiegamento di reti neurali profonde su dispositivi hardware con risorse limitate (smartphone, microcontrollori IoT) richiede una drastica riduzione dell'impronta computazionale del modello. Questo risultato si ottiene tramite la *quantizzazione*, un processo che riduce la precisione numerica dei pesi e delle attivazioni (es. passando da valori a virgola mobile a 32-bit a formati interi a 8 o 4 bit).

Ridurre la precisione comporta un inevitabile degrado dell'accuratezza del modello e introduce complesse dinamiche architetturali. Formati altamente compressi possono richiedere cicli di clock aggiuntivi per il disimballaggio dei dati (unpacking), peggiorando la latenza. Inoltre, bruschi salti di precisione tra layer adiacenti causano colli di bottiglia sul bus di memoria dovuti alle operazioni di conversione (casting). Infine, in scenari reali, i dispositivi soffrono di severi limiti fisici: budget energetici ristretti per preservare la batteria, scarsa memoria SRAM per le attivazioni di picco e incompatibilità hardware con alcune operazioni matematiche a bassa precisione.

L'obiettivo del problema è determinare il livello di precisione ottimale per ciascun layer della rete al fine di minimizzare il degrado complessivo dell'accuratezza, garantendo al contempo il rispetto di tutti i vincoli capacitari, fisici e strutturali.

= Insiemi e Indici
- $L$: Insieme ordinato degli strati (layer) della rete neurale, indicizzato da $i in {1, 2, ..., N}$.
- $P$: Insieme dei livelli di precisione disponibili (es. FP32, FP16, INT8, INT4), indicizzato da $j$.
- $S$: Sottoinsieme di strati critici o ipersensibili all'errore, con $S subset L$.
- $U$: Insieme di coppie incompatibili $(i, j)$ dove il layer $i$ non è supportato dall'hardware alla precisione $j$.

= Parametri
- $M_(i j)$: Memoria occupata dai pesi del layer $i$ se quantizzato al livello $j$ (MB).
- $T_(i j)$: Latenza di inferenza del layer $i$ se quantizzato al livello $j$ (ms).
- $E_(i j)$: Consumo energetico per l'inferenza del layer $i$ alla precisione $j$ (mJ).
- $A_(i j)$: Memoria di lavoro (attivazioni) richiesta dal layer $i$ al livello $j$ (MB).
- $D_(i j)$: Degrado stimato dell'accuratezza (penalità) assegnando al layer $i$ la precisione $j$.
- $"Lvl"_(j)$: Valore intero associato al livello di precisione $j$ (es. FP32 = 0, FP16 = 1, INT8 = 2, INT4 = 3).
- $M_max$: Budget massimo di memoria globale disponibile per i pesi (MB).
- $T_max$: Budget massimo di latenza di inferenza globale tollerata (ms).
- $E_max$: Limite massimo di energia consumabile per singola inferenza (mJ).
- $"SRAM"_max$: Dimensione massima della memoria SRAM disponibile per le attivazioni (MB).
- $K_max$: Numero massimo di layer configurabili alla precisione più bassa ammissibile (es. INT4), per evitare il collasso della rete.

= Variabili Decisionali
Il problema è modellato tramite variabili binarie per l'assegnazione:
$ x_(i j) in {0, 1} quad forall i in L, j in P $
Assume valore 1 se al layer $i$ viene assegnata la precisione $j$, 0 altrimenti.

= Modello Matematico

== Funzione Obiettivo
Minimizzare il degrado totale introdotto dalla quantizzazione su tutta la topologia della rete.
$ min sum_(i in L) sum_(j in P) D_(i j) x_(i j) $

== Vincoli di Base e Capacitari

*1. Assegnazione Unica (Multi-Choice Knapsack):*
Ogni layer deve essere configurato con esattamente un formato di precisione.
$ sum_(j in P) x_(i j) = 1 quad forall i in L $

*2. Budget di Memoria Globale (Pesi):*
Lo spazio totale occupato dai pesi della rete non deve superare la memoria non volatile.
$ sum_(i in L) sum_(j in P) M_(i j) x_(i j) <= M_max $

*3. Budget di Latenza:*
Il tempo totale di esecuzione non deve violare i requisiti real-time del dispositivo.
$ sum_(i in L) sum_(j in P) T_(i j) x_(i j) <= T_max $

*4. Budget Energetico:*
L'assorbimento termico ed elettrico per inferenza deve rimanere entro il limite consentito.
$ sum_(i in L) sum_(j in P) E_(i j) x_(i j) <= E_max $

== Vincoli Architetturali e di Rete

*5. Sensibilità Architetturale:*
I layer inclusi nell'insieme $S$ non possono eccedere una soglia massima di compressione (qui fissata convenzionalmente al livello 1, corrispondente a FP16).
$ sum_(j in P) "Lvl"_(j) x_(i j) <= 1 quad forall i in S $

*6. Smoothness del Casting:*
Per evitare colli di bottiglia nel bus dati, il salto numerico tra layer consecutivi è vincolato. La disuguaglianza del valore assoluto è linearizzata nei seguenti due vincoli:
$ sum_(j in P) "Lvl"_(j) x_(i j) - sum_(j in P) "Lvl"_(j) x_((i+1) j) <= 1 quad forall i in {1, ..., N-1} $
$ sum_(j in P) "Lvl"_(j) x_((i+1) j) - sum_(j in P) "Lvl"_(j) x_(i j) <= 1 quad forall i in {1, ..., N-1} $

== Vincoli Fisici di Esecuzione

*7. Memoria di Lavoro di Picco (SRAM bottleneck):*
Durante l'esecuzione sequenziale, la somma della memoria necessaria per mantenere l'output del layer precedente, i pesi del layer corrente e allocare l'output corrente non deve superare la SRAM.
$ A_((i-1) k) x_((i-1) k) + M_(i j) x_(i j) + A_(i j) x_(i j) <= "SRAM"_max quad forall i in L, forall k,j in P $

*8. Incompatibilità Hardware:*
Alcune combinazioni di operazioni matematiche e formati di dati non sono supportate dall'acceleratore NPU.
$ x_(i j) = 0 quad forall (i, j) in U $

*9. Limite di Compressione Estrema:*
Per impedire il concatenamento incontrollato dell'errore (Error Compounding), il numero globale di layer spinti alla precisione infima (es. $j_"estremo"$) è superiormente limitato.
$ sum_(i in L) x_(i, j_"estremo") <= K_max $

/*= Considerazioni Algoritmiche
Il problema formulato è un programma lineare intero misto (MIP). L'ampio utilizzo di vincoli logici, accoppiato a disuguaglianze strutturali come la linearizzazione dei valori assoluti e l'incompatibilità binaria, genera un elevato livello di degenerazione nei vertici del politopo del rilassamento continuo. 
Durante il processo di risoluzione tramite algoritmi esatti (es. Branch-and-Bound), questa configurazione rende l'esplorazione suscettibile a cicli infiniti. L'adozione rigorosa della regola di Bland per la discriminazione della variabile entrante e uscente nelle fasi di pivot del Simplesso risulta matematicamente cruciale per garantire l'avanzamento dell'algoritmo verso la regione ottima e certificare la convergenza.
*/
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