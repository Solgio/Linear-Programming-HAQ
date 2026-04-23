#set document(title: "Hardware-Aware Optimization for Neural Networks", author: "Operations Research")
#set page(paper: "a4", margin: (x: 2.5cm, y: 2.5cm))
#set text(font: "New Computer Modern", size: 11pt, lang: "en")
#set heading(numbering: "1.")
#set par(justify: true)

// ==========================================
// TITLE PAGE
// ==========================================
#align(center)[
  // University Header
  #text(size: 14pt, weight: "bold", tracking: 1pt)[UNIVERSITY OF PADUA] \
  #v(0.5em)
  #text(size: 12pt)[Department of Mathematics Tullio Levi-Civita] \
  #v(0.5em)
  #text(size: 12pt, style: "italic")[Operations Research Course] \
  
  #v(4cm)
  
  // Main Title
  #text(size: 22pt, weight: "bold", fill: rgb("#1a365d"))[
    Hardware-Aware Optimization for Neural Network Quantization
  ] \
 
  #v(1cm)
  
  // Subtitle (Summarizes the mathematical essence of the work)
  #text(size: 15pt, fill: rgb("#4a5568"))[
    MILP Modeling, Pareto Frontier Analysis 
  ] \
  
  #v(2cm)
  
  // Thin decorative line
  #line(length: 60%, stroke: 1.5pt + rgb("#2b6cb0"))
  
  #v(4cm)
]

// Grid to align Student on the left and Professor on the right
#grid(
  columns: (1fr, 1fr),
  align: (left, right),
  [
    #text(weight: "bold", size: 12pt)[Author:] \
    #text(size: 12pt)[Lorenzo Soligo]
  ],
  [
    #text(weight: "bold", size: 12pt)[Professor:] \
 
    #text(size: 12pt)[Prof. Luigi De Giovanni]
  ]
)

#align(center)[
  #v(1fr) // This command dynamically pushes the date to the bottom of the page
  #text(size: 12pt)[Academic Year 2025/2026]
]

// Page break to start the actual document
#pagebreak()

= Problem Scope
In the context of Edge AI and TinyML, the deployment of deep neural networks on hardware devices with limited resources (smartphones, IoT microcontrollers) requires a drastic reduction of the computational footprint. This is achieved through *quantization*, a process that reduces the numerical precision of weights and activations.
Reducing precision entails an inevitable degradation of accuracy and introduces complex architectural dynamics. Highly compressed formats worsen latency due to unpacking operations, while abrupt precision shifts between adjacent layers cause bottlenecks on the data bus. The objective is to determine the optimal precision level for each layer, minimizing the overall degradation while ensuring compliance with capacity, physical, and structural constraints.

= Sets and Indices
- $L$: Ordered set of neural network layers, indexed by $i in {1, 2, ..., N}$.
- $P$: Set of available precision levels (FP32, FP16, INT8, INT4), indexed by $j$.
- $S$: Subset of critical or error-hypersensitive layers, with $S subset L$.
- $U$: Set of incompatible pairs $(i, j)$ where layer $i$ is not supported by the hardware at precision $j$.

= Parameters
- $M_(i j)$: Memory occupied by the weights of layer $i$ at level $j$ (MB).
- $T_(i j)$: Inference latency of layer $i$ at level $j$ (ms).
- $E_(i j)$: Energy consumption for the inference of layer $i$ at precision $j$ (mJ).
- $A_(i j)$: Working memory (activations) required by layer $i$ at level $j$ (MB).
- $D_(i j)$: Estimated accuracy degradation (penalty) assigning precision $j$ to layer $i$.
- $"Lvl"_j$: Integer value associated with precision level $j$ (e.g., FP32 = 0, FP16 = 1, INT8 = 2, INT4 = 3).
- $M_"max"$: Maximum global memory budget for weights (MB).
- $T_"max"$: Maximum global tolerated latency budget (ms).
- $E_"max"$: Maximum energy limit for a single inference (mJ).
- $"SRAM"_"max"$: Maximum SRAM memory size for activations (MB).
- $K_"max"$: Maximum number of layers configurable at the lowest precision.
- $"Lvl"^S_"max"$: Maximum quantization level allowed for critical layers in $S$.
- $Delta_"max"$: Maximum numerical jump tolerated between consecutive layers.

== Dataset CSV Schema
Each CSV file contains both layer-wise profiling data and global scenario thresholds. Threshold columns are expected to have a single unique value within each dataset.

#table(
  columns: (2fr, 3fr),
  align: (left, left),
  inset: 6pt,
  stroke: 0.5pt,
  [CSV Column], [Role in the model],
  [Layer], [Layer identifier $i$],
  [Precision], [Candidate format $j$ (FP32, FP16, INT8, INT4)],
  [Level], [Integer encoding of level $"Lvl"_j$],
  [Memory_MB], [Parameter $M_(i j)$],
  [Latency_ms], [Parameter $T_(i j)$],
  [Degradation], [Parameter $D_(i j)$],
  [Is_Sensitive], [Flag for membership in critical subset $S$],
  [Activation_MB], [Parameter $A_(i j)$ used in the peak-memory constraint],
  [IS_COMPATIBLE], [Boolean compatibility flag for pair $(i,j)$],
  [SRAM_MAX_MB], [Global threshold $"SRAM"_"max"$],
  [MAX_MEMORY_MB], [Global threshold $M_"max"$],
  [MAX_LATENCY_MS], [Global threshold $T_"max"$],
  [LVL_MAX_S], [Global threshold $"Lvl"^S_"max"$],
  [DELTA_MAX], [Global threshold $Delta_"max"$],
  [PARETO_LAT_START_MS], [Initial bound of Pareto sweep],
  [PARETO_LAT_END_MS], [Final bound of Pareto sweep],
  [PARETO_LAT_STEP_MS], [Step of Pareto sweep]
)

= Decision Variables
$x_(i j) in {0, 1} quad forall i in L, j in P$
Takes value 1 if precision $j$ is assigned to layer $i$, 0 otherwise.

= Mathematical Model
== Objective Function
Minimize the total degradation introduced by quantization:
$min sum_(i in L) sum_(j in P) D_(i j) x_(i j)$

== Capacity and Structural Constraints
*1. Unique Assignment (Multi-Choice Knapsack):*
$sum_(j in P) x_(i j) = 1 quad forall i in L$

*2. Global Memory Budget (Weights):*
$sum_(i in L) sum_(j in P) M_(i j) x_(i j) <= M_"max"$

*3. Latency Budget:*
$sum_(i in L) sum_(j in P) T_(i j) x_(i j) <= T_"max"$

*4. Architectural Sensitivity:*
$sum_(j in P) "Lvl"_j x_(i j) <= "Lvl"^S_"max" quad forall i in S$

*5. Casting Smoothness:*
$sum_(j in P) "Lvl"_j x_(i j) - sum_(j in P) "Lvl"_j x_((i+1) j) <= Delta_"max" quad forall i in {1, ..., N-1} $
$sum_(j in P) "Lvl"_j x_((i+1) j) - sum_(j in P) "Lvl"_j x_(i j) <= Delta_"max" quad forall i in {1, ..., N-1} $

*6. Peak Working Memory (SRAM bottleneck):*
$sum_(k in P) A_((i-1) k) x_((i-1) k) + sum_(j in P) (M_(i j) + A_(i j)) x_(i j) <= "SRAM"_"max" quad forall i in {2, ..., N}$

*7. Hardware Incompatibility:*
$x_(i j) = 0 quad forall (i, j) in U$

#pagebreak()

= Technical Report: Optimization and Results Analysis

== Methodological Note on Datasets
The topological and performance profiles used for validating the mathematical model (e.g., ResNet, MobileNet, TinyBERT, YOLO-Micro) are based on synthetic datasets specifically generated for this study. The exact extraction of the memory footprint and latency per single layer on real hardware would require the use of _low-level profiling_ frameworks (such as NVIDIA TensorRT or Apache TVM), which fall outside the strictly mathematical scope of this Operations Research project. However, the synthesized parameters accurately reflect empirical dynamics known in the literature: memory scalability as precision varies, the non-linear latency overhead due to _unpacking_ operations, and the marked hypersensitivity to degradation of specific architectural layers (such as Attention in Transformers or Classifiers in CNNs). The use of these controlled scenarios allows for fully stressing the MILP constraints and validating the solver's behavior in a mathematically coherent and realistic environment.

In the executable code, operational thresholds ($M_"max"$, $T_"max"$, $"Lvl"^S_"max"$, $Delta_"max"$, and Pareto sweep bounds) are handled as *data* and read directly from the CSV files. Each dataset therefore contains both layer-wise profiling values and global scenario parameters, preserving the separation between mathematical model and data instance.

== Software Infrastructure
The software infrastructure was developed in Python, separating data management (`pandas`) from the optimization engine (`gurobipy`). This allows the MILP to dynamically adapt to any network topology (CNN, Transformer).\
Furthermore, the `matplotlib` and `seaborn` libraries were used for visualizing the results, with particular attention to clarity and the effective communication of trade-offs.

== Parameter Calibration: Physical and Architectural Justification
The values assigned to the model parameters are not purely speculative, but derive from precise hardware restrictions and peculiarities inherent to Machine Learning:

For engineering consistency, these values are not hardcoded in the Python source: they are defined in the datasets and validated on load (single unique value per threshold column within each file).

- *Hardware Budget ($M_"max"$, $T_"max"$):* Memory and latency limits were calibrated to simulate real Edge device profiles. For example, a limit $M_"max" = 60.0$ MB reflects the capabilities of a high-end IoT microcontroller (e.g., STM32H7 series), while raising it to $130.0$ MB simulates a neural coprocessor (NPU) for smartphones. Setting budgets so closely to physical reality significantly restricts the feasible space, increasing the risk of degeneracy in the polytope vertices. In this context, the strict application of Bland's rule proves fundamental in guiding the Simplex out of any algorithmic stalls.
- *Sensitivity Threshold ($"Lvl"^S_"max" = 1$):* The choice to limit the compression of critical layers (such as Attention in Transformers or Classifier Heads in CNNs) to level 1 (FP16) rests on well-documented empirical foundations in the literature. Integer formats (INT8/INT4) destroy gradients and the representation of non-uniform distributions typical of these layers, causing a phenomenon known as _catastrophic forgetting_. The constraint guarantees that the logical "brain" of the network remains mathematically intact.
- *Casting Smoothness ($Delta_"max" = 1$):* In real hardware architectures, passing data from a floating-point layer (FP32) directly to a 4-bit one (INT4) requires complex _bit-shifting_ operations and buffer realignments in the SRAM, which cause pipeline stalls in the CPU. Imposing a maximum delta equal to 1 forces the solver to create gradual "descent ramps" (e.g., FP16 $->$ INT8 $->$ INT4), optimizing the use of the data bus.

== Adaptive Behavior on Datasets
The model's execution on different architectures demonstrated the system's flexibility:
- *Dataset ResNet (Infeasibility):* A "heavy" network that highlighted _Mathematical Infeasibility_ for standard budgets (e.g., $M_"max" = 60.0$ MB). Mathematical analysis reveals that only the sensitive layers locked in FP16 by the constraint $"Lvl"^S_"max"$ (`conv1_in` and `fc_out`) saturate more than half the budget (32.5 MB). Even when compressing the remaining residual blocks to the maximum allowable level (INT4) (30.62 MB), the absolute minimum requirement stands at 63.12 MB, clearly violating the maximum capacity. Lacking a feasible solution space, the algorithm (which, thanks to Bland's rule, avoids stationary cycles during Phase I of the Simplex and concludes the search in finite time) required the use of Gurobi's IIS (Irreducible Inconsistent Subsystem) function. This tool allowed for formally isolating and certifying the logical conflict between memory and architectural sensitivity constraints, mathematically demonstrating the need for a hardware upgrade for this specific network.
- *Dataset MobileNet:* Natively compressed, the network shows high sensitivity. The solver adopts conservative strategies (FP16/INT8) to avoid accuracy drops.
#figure(
 image("./src/img/mobile.png", width: 85%),
  caption: [Memory Footprint: Uniform baseline (FP32) compared to the optimal Mixed-Precision allocation.]
)
- *Dataset TinyBERT:* The solver recognizes internal hierarchies, preserving Attention at high precision and massively compressing Feed-Forward (FFN) blocks.
#figure(
 image("./src/img/tinybert.png", width: 85%),
  caption: [Memory Footprint: Uniform baseline (FP32) compared to the optimal Mixed-Precision allocation.]
)
- *Dataset YOLO-Micro (Feasible):* Highlighted the dynamics of the smoothness parameter ($Delta_"max"$). To keep Stem and Head at high precision, the solver gradually fades the precision along the Backbone, creating an optimal "hourglass" configuration.
#figure(
 image("./src/img/yolo.png", width: 85%),
  caption: [Memory Footprint: Uniform baseline (FP32) compared to the optimal Mixed-Precision allocation.]
)

== The Pareto Frontier: Trade-off Analysis
In addition to the single solution, the algorithm iteratively restricts the latency budget to trace the *Pareto Frontier* on the TinyBERT architecture. The analysis reveals the trend of the trade-off:

+ *Relaxed Zone (30 ms):* Minimal degradation (2.8). The solver uses high-precision formats.
+ *Elbow Point at 28 ms:* The graph shows a brutal jump between 28 ms and 27 ms, where the degradation suddenly shifts from 3.1 to 4.2. To shave off a single millisecond, the solver is forced into a massive _downgrade_ on central FFN blocks. The configuration at 28 ms empirically emerges as the optimal engineering compromise.
+ *Plateau and Physical Wall:* Between 27 ms and 26 ms the line is horizontal, indicating that the configuration does not change. Below 25 ms, the solver returns the _Infeasible_ state: architectural constraints prevent operation, sanctioning the hardware's physical limit.
#figure(
  image("./src/img/pareto.png", width: 85%),
  caption: [Pareto Frontier: Trade-off between the allowed latency budget and accuracy degradation.]
)

== Analysis of the Implementation in Gurobipy
The translation of the mathematical model into Python code using the `gurobipy` library presents some implementation steps of particular interest, where Operations Research theory merges with software engineering.

*1. Vectorization of the Objective Function*\
Instead of manually iterating over all layers and precisions, the implementation leverages the integration between `pandas` and `gurobipy` via the `.prod()` method:
```python
deg_dict = df['Degradation'].to_dict()
model.setObjective(x.prod(deg_dict), GRB.MINIMIZE)
```
This executes a vectorized scalar product, optimizing the construction of the solver's internal sparse matrix and accelerating the presolve phase.

*2. Dynamic Management of Subsets (Sensitive Layers)*\
The code avoids _hardcoded_ constants on two fronts: it dynamically filters the subset $S$ of critical layers and reads global thresholds directly from the dataset:
```python
required_threshold_cols = ['MAX_MEMORY_MB', 'MAX_LATENCY_MS', 'LVL_MAX_S', 'DELTA_MAX']
MAX_MEMORY_MB = get_unique_threshold(df, 'MAX_MEMORY_MB', float)
MAX_LATENCY_MS = get_unique_threshold(df, 'MAX_LATENCY_MS', float)
LVL_MAX_S = get_unique_threshold(df, 'LVL_MAX_S', int)
DELTA_MAX = get_unique_threshold(df, 'DELTA_MAX', int)

sensitive_layers = df[df['Is_Sensitive']].index.get_level_values('Layer').unique()
for i in sensitive_layers:
    model.addConstr(gp.quicksum(lvl_dict[i, j] * x[i, j] for j in precisions) <= LVL_MAX_S)
```
This keeps the model generalizable to any input architecture and makes numeric limits part of the data instance.

*3. Linearization of the Absolute Value (Smoothness Constraints)*\
To limit the precision jump $|"Lvl"_"curr" - "Lvl_""next"| <= Delta_"max"$, the non-linear inequality was split into two specular constraints:
```python
model.addConstr(lvl_curr - lvl_next <= DELTA_MAX, name=f"Smooth_Pos_{l_curr}")
model.addConstr(lvl_next - lvl_curr <= DELTA_MAX, name=f"Smooth_Neg_{l_curr}")
```
This ensures that the solution space remains a convex polytope, a requirement to preserve the problem's MILP nature.

*4. Implementation of the Epsilon-Constraint Method (Pareto Frontier)*\
To trace the Pareto Frontier, the code does not solve a combined multi-objective problem, but elegantly implements the *Epsilon-Constraint Method*. The objective function remains rigidly focused on a single metric (minimizing accuracy degradation), while the other competing parameter (latency) is treated as a capacity constraint that is progressively tightened through a data-parameterized iterative loop:
```python
PARETO_LAT_START_MS = get_unique_threshold(df, 'PARETO_LAT_START_MS', float)
PARETO_LAT_END_MS = get_unique_threshold(df, 'PARETO_LAT_END_MS', float)
PARETO_LAT_STEP_MS = get_unique_threshold(df, 'PARETO_LAT_STEP_MS', float)

for latenza_target in np.arange(PARETO_LAT_START_MS, PARETO_LAT_END_MS, PARETO_LAT_STEP_MS):
    # ... iterazione del modello ...
    model.addConstr(x.prod(lat_dict) <= latenza_target)
```
This "sweeping" approach exactly maps the optimal trade-offs, ensuring the capture of the real Elbow Point without having to assign arbitrary and subjective weights to the two objectives.

*5. Logical Management of Infeasibility and Stability*\
The iterative loop is designed to self-regulate. Instead of requiring an a priori known or manually calculated lower bound, it exploits the state of Gurobi's mathematical engine as a termination condition (`break`):
```python
elif model.status == GRB.INFEASIBLE:
    break # Muro Fisico raggiunto
```
When the latency constraint drops below the physical structural limit of the device (dictated by the $"Lvl"^S_"max"$ and $Delta_"max"$ restrictions), the solution space empties. The solver declares infeasibility and cleanly interrupts the loop. Even in these stressful iterative scenarios, where the polytope is progressively squeezed generating increasingly degenerate vertices, the use of Bland's rule for pivot selection ensures algorithmic stability, guaranteeing that the solver identifies infeasibility in finite time without ever stalling.
#pagebreak()


== Bibliographical References

#set text(size: 10pt)
#set list(marker: ([1], [2], [3], [4]))

- K. Wang, Z. Liu, Y. Lin, J. Lin, and S. Han, #link("[https://openaccess.thecvf.com/content_CVPR_2019/papers/Wang_HAQ_Hardware-Aware_Automated_Quantization_With_Mixed_Precision_CVPR_2019_paper.pdf](https://openaccess.thecvf.com/content_CVPR_2019/papers/Wang_HAQ_Hardware-Aware_Automated_Quantization_With_Mixed_Precision_CVPR_2019_paper.pdf)")[
  *"HAQ: Hardware-Aware Automated Quantization with Mixed Precision"*
]
, in IEEE Conference on Computer Vision and Pattern Recognition (CVPR), 2019. \
  _Justifies V1, V3, V4: demonstrates the effectiveness of the mixed-precision approach based on hardware feedback compared to the uniform approach._

- J. Lin et al., #link("[https://proceedings.neurips.cc/paper/2021/file/1371bccec2447b5aa6d96d2a540fb401-Paper.pdf](https://proceedings.neurips.cc/paper/2021/file/1371bccec2447b5aa6d96d2a540fb401-Paper.pdf)")[*"MCUNetV2: Memory-Efficient Patch-based Inference for Tiny Deep Learning"*], in Advances in Neural Information Processing Systems (NeurIPS), 2021. \
  _Justifies V7: formalizes the severe problem of the SRAM limit (often < 512kB) caused by activation peaks of the initial layers._

- A. R. et al., #link("[https://ieeexplore.ieee.org/stamp/stamp.jsp?tp=&arnumber=10988610](https://ieeexplore.ieee.org/stamp/stamp.jsp?tp=&arnumber=10988610)")["POQ: is there a Pareto-Optimal Quantization strategy for Deep Neural Networks?"], IEEE Xplore, 2024. \
  _Justifies V3, V4: rigorously analyzes quantization trade-offs to optimize energy and latency against accuracy loss._

- Y. et al., #link("[https://arxiv.org/pdf/2601.14549](https://arxiv.org/pdf/2601.14549)")[*"QMC: Efficient SLM Edge Inference via Outlier-Aware Quantization and Emergent Memories Co-Design"*], arXiv preprint, 2026. \
  _Justifies V7 and bottlenecks: discusses bandwidth contention and the need to adapt data formats to the low density of fast memories._