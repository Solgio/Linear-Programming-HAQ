# ⚡ TinyML Quantization Optimizer: MILP Meets Edge AI

![Status: Work in Progress](https://img.shields.io/badge/Status-Work_in_Progress-orange.svg)
[![Optimization: Gurobi](https://img.shields.io/badge/Optimization-Gurobi-red.svg)](https://www.gurobi.com/)
[![Data: Pandas](https://img.shields.io/badge/Data-Pandas-150458.svg)](https://pandas.pydata.org/)

> **Squeezing massive Neural Networks into microscopic hardware—without destroying accuracy.**

Deploying Large Language Models (LLMs) and Deep Neural Networks on resource-starved Edge devices (IoT, smartphones, microcontrollers) requires drastic memory reduction. The standard industry approach—uniformly crushing every layer to INT8—often obliterates model accuracy and completely ignores physical hardware bottlenecks like SRAM limits and data-bus casting overhead.

This project treats **Mixed-Precision Quantization** not as a guessing game, but as a rigorous mathematical optimization problem. By framing Neural Architecture Search through the lens of **Mixed-Integer Linear Programming (MILP)**, we mathematically guarantee the optimal bitwidth for every single layer.

---

## 🚀 The Paradigm Shift

| Approach | Accuracy | Hardware Compliance | Mathematical Guarantee |
| :--- | :--- | :--- | :--- |
| ❌ **Uniform Quantization** | Often Degraded | Low (Ignores SRAM peaks) | None |
| ⚠️ **Heuristic Search** | Variable | Medium | None |
| ✅ **Our MILP Optimizer** | **Maximized** | **Strict (100% Compliant)** | **Yes (Global Optimum)** |

---

## 🛤️ Conceptual Workflow

```text
[ 📊 Network Profiling Data ]
             │
             ▼
[ 🧮 MILP Mathematical Model ] ⟵ Applies Physical Hardware Constraints
             │
             ▼
[ ⚙️ Gurobi Solver Engine ]
             │
             ▼
[ 🎯 Pareto-Optimal Mixed-Precision Architecture ]
```
## 🧠 Core Features & Hardware Constraints

This optimizer goes far beyond simple memory counting. It ingests profiling data via `pandas` and builds a hyper-realistic mathematical model using `gurobipy` that respects the actual physics of the target silicon:

* 🎒**The Multi-Choice Knapsack Core:** Intelligently selects exactly one precision format (FP32, FP16, INT8, INT4) per layer to minimize overall accuracy degradation.
* ⚡**Peak SRAM Bottleneck Prevention:** Dynamically models memory allocation for tensor activations, ensuring the device's ultra-fast (but tiny) SRAM is never overwhelmed during sequential forward passes.
* 🔋**Global Capacity & Energy Budgets:** Enforces strict upper bounds on Non-Volatile Memory (Weights), Global Inference Latency, and Power Consumption.
* 🔀**Zero-Overhead Casting (Smoothness):** Utilizes absolute-value linearizations to prevent abrupt numerical precision jumps between adjacent layers, eliminating data-bus conversion bottlenecks.
* 🚫**Hardware Incompatibilities:** Hard logical constraints that prevent the assignment of unsupported mathematical operations to specific NPUs/Accelerators.

## 📁 Dataset-Driven Thresholds

Global thresholds are stored directly inside each CSV file (not hardcoded in Python). The notebook reads and validates them before building the MILP.

Each row now includes the following scenario columns:

- `Activation_MB`
- `IS_COMPATIBLE`
- `SRAM_MAX_MB`
- `MAX_MEMORY_MB`
- `MAX_LATENCY_MS`
- `LVL_MAX_S`
- `DELTA_MAX`
- `PARETO_LAT_START_MS`
- `PARETO_LAT_END_MS`
- `PARETO_LAT_STEP_MS`

Expected convention: each threshold column must have a single unique value within the same CSV file. This allows changing scenarios per architecture dataset without modifying the model code.

## 🚧 Project Roadmap
This project is currently under active development. Upcoming milestones include:

- [x] Mathematical formulation and constraint definition. Waiting for professor approval.

- [ ] Core MILP model implementation in Python using gurobipy.

- [ ] Data ingestion pipeline utilizing pandas for network profiling datasets.

- [ ] Experimental validation and generation of Pareto frontiers.
