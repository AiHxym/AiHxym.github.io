<center>

# ibUMAP: Coherent and Scalable Field Evaluation for UMAP Optimization

## (<a href="https://iclr.cc/Conferences/2027">International Conference on Learning Representations (ICLR) 2027</a>)

### Bin Chen<sup>1</sup>&nbsp; &nbsp; <a href="http://www.yumengxue.net/" target="_blank">Yumeng Xue</a><sup>1,*</sup>&nbsp; &nbsp; Patrick Paetzold<sup>1</sup>&nbsp; &nbsp; <a href="http://www.yunhaiwang.net/" target="_blank">Yunhai Wang</a><sup>2</sup>&nbsp; &nbsp; <a href="https://www.cgmi.uni-konstanz.de/en/persons/prof-dr-oliver-deussen/" target="_blank">Oliver Deussen</a><sup>1</sup>&nbsp; &nbsp;
<sup>**1**</sup>**University of Konstanz** &nbsp;
<sup>**2**</sup>**Renmin University of China** &nbsp;
<sup>**\***</sup>**Corresponding author** &nbsp;

</center>

## Abstract
UMAP achieves scalable layout optimization through stochastic negative sampling. However, this stochasticity can lead to unstable embeddings across reruns and downstream reuse, as the estimated repulsive forces depend on the ordering of sampling events. We present ibUMAP, a coherent field-based alternative that evaluates attraction and repulsion from a shared embedding snapshot and applies them synchronously. Its degree-weighted repulsive field is motivated by the conditional expectation of negative sampling for a fixed embedding and represented by three scalar moments, which are evaluated efficiently on CPUs and GPUs using an interpolation-based FFT scheme. This formulation avoids explicit all-pairs computations while inducing optimization dynamics that differ from those of standard online UMAP. Controlled experiments show that synchrony and kernel capping alter the local-global fidelity trade-off, whereas FFT evaluation produces small average changes in final quality. End-to-end benchmarks show median speedups of 3.29x unseeded and 5.79x seeded over umap-learn on CPU, and 1.44x over cuML on million-scale datasets under unseeded GPU execution. These gains accompany greater run-to-run stability and measurable fidelity trade-offs.

## Materials
**Preprint**: <a href="https://arxiv.org/abs/2610.01445" target="_blank">arXiv:2610.01445</a>

## Highlights
- A **coherent field-based formulation** that replaces UMAP's stochastic negative sampling: attraction and repulsion are evaluated from one shared embedding snapshot and applied synchronously, removing the dependence on sampling order that makes reruns unstable.
- A **degree-weighted repulsive field** represented by three scalar moments, motivated by the conditional expectation of negative sampling for a fixed embedding.
- An **interpolation-based FFT scheme** that evaluates these moments on CPUs and GPUs without explicit all-pairs computation.
- **Median speedups of 3.29× (unseeded) and 5.79× (seeded)** over umap-learn on CPU, and **1.44×** over cuML on million-scale datasets under unseeded GPU execution, with greater run-to-run stability.
