# ECG Morphological Analysis and QRS Classification

This project implements an advanced system for the digital processing of electrocardiographic (ECG) signals and the morphological classification of QRS complexes. The primary objective is the automated detection of ventricular arrhythmias and bundle branch blocks through clustering techniques and statistical descriptor extraction. The system has been validated using the MIT-BIH Arrhythmia Database, allowing for a rigorous evaluation of the algorithm's performance against real-world clinical standards.

## Project Description

The repository addresses the challenge of morphological variability in biomedical signals. It implements a comprehensive pipeline that begins with digital filtering to eliminate common noise sources, such as power line interference and baseline wander, followed by precise heartbeat segmentation. A critical component of the system is the alignment correction algorithm, which utilizes local energy maximization to mitigate the effects of noise on R-peak detection, ensuring that subsequent morphological analysis remains robust and reliable.

Classification is performed using two complementary approaches. First, a method based on cross-correlation is used to group similar heartbeats. Second, specific features such as peak-to-peak amplitude, area under the curve, and deflection slopes are extracted to perform distance-threshold-based classification. The system is capable of distinguishing between normal heartbeats, premature ventricular contractions, and various types of bundle branch blocks (L, R, and B).

## Technologies and Tools

The development was conducted entirely in MATLAB, leveraging the capabilities of the Signal Processing Toolbox for filter design and spectral analysis. The core of the system utilizes clustering algorithms and statistical decision logic for label assignment. For results validation, the MIT-BIH Arrhythmia Database is employed, which is one of the most rigorous and widely recognized reference sources in digital cardiology.

## Operation and Usage

The entry point of the system is the main script `main.m`. Upon execution, the environment is automatically configured by adding the necessary dependencies from the source code and library directories. The execution flow processes the records loaded in the data directory, performs segmentation, and displays detailed visualizations of the results, including confusion matrices and butterfly plots for visual analysis of heartbeat stability.

To replicate the experiments, the signal files (.dat and .hea) must be available in the corresponding directory. The script performs a batch analysis of the selected records, comparing the system's performance in controlled noise scenarios and applying algorithmic corrections designed to recover the sensitivity and specificity of the automated diagnosis.

---
**Marc Pérez Roig**  
perezroig.marc.dev@gmail.com
