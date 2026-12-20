<center>

# ibUMAP: Coherent and Scalable Field Evaluation for UMAP Optimization

## (<a href="https://iclr.cc/Conferences/2027">International Conference on Learning Representations (ICLR) 2027</a>)

### Bin Chen<sup>1</sup>&nbsp; &nbsp; <a href="http://www.yumengxue.net/" target="_blank">Yumeng Xue</a><sup>1,*</sup>&nbsp; &nbsp; Patrick Paetzold<sup>1</sup>&nbsp; &nbsp; <a href="http://www.yunhaiwang.net/" target="_blank">Yunhai Wang</a><sup>2</sup>&nbsp; &nbsp; <a href="https://www.cgmi.uni-konstanz.de/en/persons/prof-dr-oliver-deussen/" target="_blank">Oliver Deussen</a><sup>1</sup>&nbsp; &nbsp;
<sup>**1**</sup>**University of Konstanz** &nbsp;
<sup>**2**</sup>**Renmin University of China** &nbsp;
<sup>**\***</sup>**Corresponding author** &nbsp;

</center>

| ![teaser](/papers/images/ibumap/fig1.png) |
|:--:|
| <p align="left">**Figure 1: ibUMAP: from sampled in-place updates to coherent field evaluation. (a) From shared initial coordinates, UMAP negative-sampling events update the head immediately, whereas ibUMAP evaluates a radial repulsive field at one snapshot and applies updates together. (b) Particle-to-mesh (P2M) deposition, FFT convolution with a shared capped scalar kernel, and mesh-to-particle (M2P) interpolation reconstruct R̃i from three scalar moments.**</p> |

## Abstract
UMAP achieves scalable layout optimization through stochastic negative sampling. However, this stochasticity can lead to unstable embeddings across reruns and downstream reuse, as the estimated repulsive forces depend on the ordering of sampling events. We present ibUMAP, a coherent field-based alternative that evaluates attraction and repulsion from a shared embedding snapshot and applies them synchronously. Its degree-weighted repulsive field is motivated by the conditional expectation of negative sampling for a fixed embedding and represented by three scalar moments, which are evaluated efficiently on CPUs and GPUs using an interpolation-based FFT scheme. This formulation avoids explicit all-pairs computations while inducing optimization dynamics that differ from those of standard online UMAP. Controlled experiments show that synchrony and kernel capping alter the local–global fidelity trade-off, whereas FFT evaluation produces small average changes in final quality. End-to-end benchmarks show median speedups of 3.29× unseeded and 5.79× seeded over umap-learn on CPU, and 1.44× over cuML on million-scale datasets under unseeded GPU execution. These gains accompany greater run-to-run stability and measurable fidelity trade-offs.

## Materials
**Paper**: <a href="https://yunhaiwang.net/iclr2027/ibUMAP/files/ibUMAP.pdf" target="_blank">PDF</a> <br>
**Preprint**: <a href="https://arxiv.org/abs/2610.01445" target="_blank">arXiv:2610.01445</a> <br>
**Source Code**: <a href="https://github.com/Bachery/ibUMAP" target="_blank">github.com/Bachery/ibUMAP</a>

## Results
| ![quality](/papers/images/ibumap/fig2.png) |
|:--:|
| <p align="left">**Figure 2: Paired per-dataset quality changes (later minus earlier variant; 59 datasets, seed-averaged; higher is better). Blue improves, orange worsens; diamonds are medians; numbers at right count improving datasets; triangles mark points beyond each 97.5th-percentile axis range. G→H changes attraction update and execution path; A→H is the net change from UMAP.**</p> |

| ![speed](/papers/images/ibumap/fig3.png) |
|:--:|
| <p align="left">**Figure 3: End-to-end speed and run-to-run stability. (a) CPU speedup over umap-learn under matching unseeded and seeded profiles and (b) unseeded GPU speedup over cuML and TorchDR: points are baseline/ibUMAP ratios of five-run median times and the legends give cross-dataset medians. (c) Paired 15-NN overlap differences across unseeded reruns on the same 66/71/66 pairs: positive values favor ibUMAP and diamonds mark cross-dataset medians. Colors denote the same baseline in all panels; only vertical positions in (c) are jittered.**</p> |

| ![stability](/papers/images/ibumap/fig4.png) |
|:--:|
| <p align="left">**Figure 4: The first two scheduled unseeded UMAP runs on the same frozen input, colored by HDBSCAN assignments. Cluster colors are matched by maximum cell overlap; gray denotes noise in (a,b). Run 2 is rigidly aligned to Run 1 for display, without scaling; clustering uses the original coordinates. Panel (c) locates assignment changes on Run 1, distinguishing changes between clusters from transitions to or from noise. All 56,962 cells are shown on a common coordinate scale. This pair has distance correlation ρ = 0.935, ARI 0.615, and 19.78% changed assignments.**</p> |
