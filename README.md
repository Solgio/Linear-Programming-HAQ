# TinyML Quantization Optimizer: MILP Meets Edge AI
*(An Operations Research Project — University of Padua, Academic Year 2025/2026)*

![Status: Completed](https://img.shields.io/badge/Status-Completed-success.svg)
[![Optimization: Gurobi](https://img.shields.io/badge/Optimization-Gurobi-red.svg)](https://www.gurobi.com/)
[![Data: Pandas](https://img.shields.io/badge/Data-Pandas-150458.svg)](https://pandas.pydata.org/)

> **Squeezing Deep Neural Networks into resource-starved Edge devices via mathematically guaranteed Mixed-Precision Quantization.**

Deploying Deep Neural Networks (DNNs) and Large Language Models (LLMs) on microcontrollers and IoT hardware requires drastic memory reduction. The standard industry approach—uniformly crushing every layer to a single precision format (e.g., INT8)—often degrades accuracy unpredictably and completely ignores physical hardware constraints like SRAM capacity peaks and data-bus casting overheads.

This project treats **Mixed-Precision Quantization** as a rigorous mathematical optimization problem. By framing Neural Architecture Search (NAS) through the lens of **Mixed-Integer Linear Programming (MILP)**, we mathematically guarantee the globally optimal precision allocation (FP32, FP16, INT8, INT4) for every layer of a given neural network. The objective is to minimize overall accuracy degradation while complying with strict physical hardware, capacity, and topological constraints.

---

## Mathematical Formulation
The optimization problem is modeled as a Mixed-Integer Linear Program (MILP), maintaining a convex solution space to ensure rapid solver convergence.

### Sets and Indices
- $L$: Ordered set of neural network layers, indexed by $i \in \{1, 2, \dots, N\}$.
- $P$: Set of available precision levels (FP32, FP16, INT8, INT4), indexed by $j$.
- $S \subseteq L$: Subset of critical or error-hypersensitive layers (e.g., Attention mechanisms in Transformers, Classifier Heads in CNNs).
- $U$: Set of incompatible pairs $(i, j)$ where layer $i$ is not supported by the hardware at precision $j$.

### Parameters
- $D_{i j}$: Estimated accuracy degradation (penalty) when assigning precision $j$ to layer $i$.
- $M_{i j}$: Memory occupied by the weights of layer $i$ at precision $j$ (in MB).
- $T_{i j}$: Inference latency of layer $i$ at precision $j$ (in ms).
- $A_{i j}$: Working memory (activations) required by layer $i$ at precision $j$ (in MB).
- $\text{Lvl}_j$: Integer value representing the quantization level (e.g., FP32 = 0, FP16 = 1, INT8 = 2, INT4 = 3).
- $M_{\text{max}}$: Global memory budget for weights (in MB).
- $T_{\text{max}}$: Global tolerated inference latency budget (in ms).
- $\text{SRAM}_{\text{max}}$: Maximum SRAM size for activation data (in MB).
- $\text{Lvl}^S_{\text{max}}$: Maximum quantization level allowed for critical layers.
- $\Delta_{\text{max}}$: Maximum numerical precision jump tolerated between consecutive layers (casting smoothness).

### Decision Variables
- $x_{i j} \in \{0, 1\} \quad \forall i \in L, j \in P$  
  Takes value $1$ if precision $j$ is assigned to layer $i$, and $0$ otherwise.

### Objective Function
Minimize the total accuracy degradation across the network:
$$\min \sum_{i \in L} \sum_{j \in P} D_{i j} x_{i j}$$

### Constraints
1. **Unique Assignment (Multi-Choice Knapsack):** Exactly one precision format must be selected for each layer.
   $$\sum_{j \in P} x_{i j} = 1 \quad \forall i \in L$$
2. **Global Weight Memory Budget:**
   $$\sum_{i \in L} \sum_{j \in P} M_{i j} x_{i j} \le M_{\text{max}}$$
3. **Inference Latency Budget:**
   $$\sum_{i \in L} \sum_{j \in P} T_{i j} x_{i j} \le T_{\text{max}}$$
4. **Architectural Sensitivity Restriction:** Limits the maximum quantization of critical layers to protect representations.
   $$\sum_{j \in P} \text{Lvl}_j x_{i j} \le \text{Lvl}^S_{\text{max}} \quad \forall i \in S$$
5. **Casting Smoothness (Linearized Absolute Value):** Prevents large casting hops on the data bus between adjacent layers, which cause pipeline stalls.
   $$\sum_{j \in P} \text{Lvl}_j x_{i j} - \sum_{j \in P} \text{Lvl}_j x_{(i+1) j} \le \Delta_{\text{max}} \quad \forall i \in \{1, \dots, N-1\}$$
   $$\sum_{j \in P} \text{Lvl}_j x_{(i+1) j} - \sum_{j \in P} \text{Lvl}_j x_{i j} \le \Delta_{\text{max}} \quad \forall i \in \{1, \dots, N-1\}$$
6. **Peak Working Memory (SRAM Peak):** The activation memory of the previous layer plus the activation and weight memory of the current layer (needed during forward propagation) must fit in the target hardware's SRAM.
   $$\sum_{k \in P} A_{(i-1)k} x_{(i-1)k} + \sum_{j \in P} (M_{i j} + A_{i j}) x_{i j} \le \text{SRAM}_{\text{max}} \quad \forall i \in \{2, \dots, N\}$$
7. **Hardware Incompatibility:**
   $$x_{i j} = 0 \quad \forall (i, j) \in U$$

---

## Technology Stack
- **Optimization Engine:** [Gurobi Optimizer](https://www.gurobi.com/) (via `gurobipy`) is used to solve the MILP model. Bland's rule is applied implicitly to prevent Simplex degenerate vertex stalling.
- **Data Pipeline:** [Pandas](https://pandas.pydata.org/) is used to ingest, filter, and validate dataset CSV configurations.
- **Visualization:** [Matplotlib](https://matplotlib.org/) and [Seaborn](https://seaborn.pydata.org/) for generating memory footprint comparison bar plots and mapping Pareto frontiers.
- **Development Environment:** [Jupyter Notebook](https://jupyter.org/) (`Quantizzazione.ipynb`) for interactive modeling and analysis.
- **Documentation & Reporting:** [Typst](https://typst.app/) for publishing high-quality academic papers (`Linear-Programming-HAQ.typ` and `ModellazionePLQuantizzazione.typ`).

---

## Experimental Validation & Key Achievements

The optimizer was validated across 5 neural network architectures representing diverse topologies. Operating thresholds are parsed dynamically from the dataset CSV file (zero-hardcoding in Python).

### 1. ResNet (Infeasibility & IIS Analysis)
- **Problem:** ResNet represents a heavy network where strict latency budgets ($T_{\text{max}} = 25$ ms) conflict with architectural sensitivity limits (sensitive layers locked to $\ge$ FP16).
- **Result:** The optimizer mathematically detected **Infeasibility**. Using Gurobi's **IIS (Irreducible Inconsistent Subsystem)** tool, it isolated the exact conflicting constraints—proving that ResNet cannot operate under these limits without upgrading the target hardware.

### 2. TinyBERT (Pareto Frontier Sweep)
- **Problem:** Balancing accuracy and latency in Transformer structures, where Attention weights are hypersensitive to quantization while Feed-Forward Networks (FFN) can be heavily compressed.
- **Result:** Applying the **Epsilon-Constraint method**, the optimizer swept the latency budget from 30ms to 24ms, successfully mapping the **Pareto Frontier**.
- **Elbow Point:** A clear transition point emerged at **28 ms** (degradation = 3.1), providing the optimal engineering trade-off before accuracy degraded catastrophically (degradation jumped to 4.2 at 27 ms).
<img src="src/img/tinybert.png" alt="TinyBERT Memory Allocation" width=60%>
<img src="src/img/pareto.png" alt="Pareto frontier" width=60%>

### 3. YOLO-Micro (Gradual Casting Smoothness)
- **Problem:** Object detection pipeline where stems/heads must remain at FP16 but the backbone can be compressed.
- **Result:** The smoothness constraint ($\Delta_{\text{max}} = 1$) forced the solver to fade precision gradually, creating an **"hourglass" shape** (FP16 $\rightarrow$ INT8 $\rightarrow$ INT4 $\rightarrow$ INT8 $\rightarrow$ FP16) to eliminate casting penalties on the data bus.
  <img src="src/img/yolo.png" alt="YOLO-Micro Memory Allocation" width=60%>

### 4. MobileNet & EfficientNet-Lite
- **MobileNet:** The solver successfully met budgets by selectively compressing the largest Pointwise convolution block, saving 11 MB of memory while maintaining high accuracy.
  <img src="src/img/mobile.png" alt="MobileNet Memory Allocation" width=60%>
- **EfficientNet-Lite:** Demonstrates a binding sensitivity constraint ($\text{Lvl}^S_{\text{max}} = 2$), where the solver is forced to scale sensitive layers down to exactly INT8 (level 2) to fit within a strict 42 MB weight memory budget.
  <img src="src/img/efficient.png" alt="EfficientNet-Lite Memory Allocation" width=60%>

---

## Repository Structure
```text
├── README.md                              # Project documentation
├── Linear-Programming-HAQ.pdf             # Academic paper (English version)
├── Linear-Programming-HAQ.typ             # Typst source for English paper
├── ModellazionePLQuantizzazione.pdf      # Academic paper (Italian version)
├── ModellazionePLQuantizzazione.typ      # Typst source for Italian paper
└── src/
    ├── core/
    │   └── Quantizzazione.ipynb           # Interactive Jupyter notebook (MILP Engine)
    ├── data/                              # Network profiling csv datasets
    │   ├── dataset_resnet.csv
    │   ├── dataset_mobilenet.csv
    │   ├── dataset_tinybert.csv
    │   ├── dataset_yolo_micro.csv
    │   └── dataset_efficientnet.csv
    └── img/                               # Optimization plots & visual results
```

---

## Getting Started

### 1. Prerequisites
Ensure you have Python 3.10+ and the required packages installed:
```bash
pip install gurobipy pandas matplotlib seaborn numpy jupyter
```
*Note: A Gurobi license is required. For academic use, a free license can be obtained from [Gurobi's Website](https://www.gurobi.com/academia/academic-program-and-licenses/).*

### 2. Execution
Open the Jupyter notebook and run all cells:
```bash
jupyter notebook src/core/Quantizzazione.ipynb
```
To run different architectural profiling tests, uncomment the desired CSV load line in the dataset section:
```python
# df = pd.read_csv('dataset_tinybert.csv')
```

---

## Academic Context
This project was developed for the **Operations Research** course at the **University of Padua** (Department of Mathematics "Tullio Levi-Civita").
- **Author:** Lorenzo Soligo
- **Professor:** Prof. Luigi De Giovanni
- **Academic Year:** 2025/2026

---

## References
1. **HAQ:** Wang et al., *"HAQ: Hardware-Aware Automated Quantization with Mixed Precision"*, CVPR 2019.
2. **MCUNetV2:** Lin et al., *"MCUNetV2: Memory-Efficient Patch-based Inference for Tiny Deep Learning"*, NeurIPS 2021.
3. **POQ:** R. et al., *"POQ: is there a Pareto-Optimal Quantization strategy for Deep Neural Networks?"*, IEEE Xplore 2024.
4. **Q-BERT:** Shen et al., *"Q-BERT: Hessian Based Ultra Low Precision Quantization of BERT"*, AAAI 2020.
